"""Check both display modes, goal rollover, bezel fit and cold starts on Garmin's simulator."""

import math
from pathlib import Path
from tempfile import TemporaryDirectory

from PIL import Image, ImageChops

from simulator import capture

DEVICE = "instinct3amoled45mm"


def overcast(code):
    return code.replace("var layers = covers[i];", "var layers = [100, 100, 100];")


def next_minute(code):
    return (
        code.replace("self.demoMinute = 10;", "self.demoMinute = 11;")
        .replace("new DailyWeekly(50, 150, 300)", "new DailyWeekly(50, 750, 300)")
        .replace("self.minuteModel.recoveryTime = 17;", "self.minuteModel.recoveryTime = 96;")
        .replace("self.minuteModel.stress = 33;", "self.minuteModel.stress = 88;")
        .replace("var layers = covers[i];", "var layers = [100, 100, 100];")
        .replace(
            "row[CloudForecast.ROW_INDEX] = (layers[0] << 16) | (layers[1] << 8) | layers[2];",
            "row[CloudForecast.ROW_INDEX] = i == 8 ? null : (layers[0] << 16) | (layers[1] << 8) | layers[2];",
        )
    )


def triple_goal(code):
    return code.replace("new DailyWeekly(50, 150, 300)", "new DailyWeekly(50, 1050, 300)")


def quad_goal(code):
    return code.replace("new DailyWeekly(50, 150, 300)", "new DailyWeekly(50, 1350, 300)")


def cold_start(code):
    return (
        code.replace("self.weatherModel.sun = new SunModel(55.68, 12.57);", "self.weatherModel = new WeatherModel();")
        .replace("new DailyWeekly(24000, 24000, 10000)", "new DailyWeekly(0, 0, 10000)")
        .replace("new DailyWeekly(50, 150, 300)", "new DailyWeekly(0, 0, 300)")
        .replace("self.minuteModel.stress = 33;", "self.minuteModel.stress = null;")
    )


def frame(folder, name="watch-screen.png"):
    with Image.open(folder / name) as image:
        return image.convert("RGB")


def has_grey_contour(image, box):
    for _, (r, g, b) in image.crop(box).getcolors(maxcolors=4096):
        if max(r, g, b) >= 80 and max(r, g, b) - min(r, g, b) <= 30:
            return True
    return False


def ring_point(cw_deg, radius=187):
    rad = math.radians(cw_deg)
    return (int(round(195 + radius * math.sin(rad))), int(round(195 - radius * math.cos(rad))))


def has_gold(image, box):
    for _, (r, g, b) in image.crop(box).getcolors(maxcolors=4096):
        if r >= 180 and g >= 120 and b <= 90:
            return True
    return False


def check_forecast(day, following, cold, day_aod, following_aod, cold_aod):
    graph = (43, 211, 349, 277)
    assert not cold.crop(graph).getbbox(), "Forecast visible with no weather"
    assert not cold_aod.crop(graph).getbbox(), "AOD forecast visible with no weather"
    track = cold.getpixel((100, 79))
    assert track != (0, 0, 0), "Empty track pixel must be non-black"
    panel_bg = following.getpixel((324, 267))
    plot_rgb = day.crop((51, 215, 339, 271))
    for y in (10, 24, 38):
        for x in range(plot_rgb.width):
            rgb = plot_rgb.getpixel((x, y))
            assert rgb != panel_bg and rgb != (0, 0, 0), f"Gap in overcast band at ({x}, {y}): {rgb}"
        for x in range(220, plot_rgb.width - 2):
            r, g, b = plot_rgb.getpixel((x, y))
            assert max(r, g, b) >= 50 and max(r, g, b) - min(r, g, b) <= 25, f"Expected cloud pixel at ({x}, {y}): {(r, g, b)}"
    for center_y in (225, 239, 253):
        assert has_grey_contour(day_aod, (265, center_y - 8, 335, center_y + 8)), f"Grey cloud contour missing in AOD at y={center_y}"
    missing_mid_x = 251
    prev_mid_x = 227
    next_mid_x = 275
    for center_y in (225, 239, 253):
        assert following.getpixel((missing_mid_x, center_y)) == track, f"Missing track absent at y={center_y}"
        assert following.getpixel((missing_mid_x, center_y - 5)) == panel_bg, f"Missing hour leaked cloud fill at y={center_y}"
        assert following.getpixel((prev_mid_x, center_y - 5)) != panel_bg, f"Previous valid hour missing cloud at y={center_y}"
        assert following.getpixel((next_mid_x, center_y - 5)) != panel_bg, f"Next valid hour missing cloud at y={center_y}"
        assert not has_grey_contour(following_aod, (missing_mid_x - 3, center_y - 8, missing_mid_x + 3, center_y - 4)), f"Missing hour leaked AOD cloud contour at y={center_y}"
        assert has_grey_contour(following_aod, (prev_mid_x - 3, center_y - 8, prev_mid_x + 3, center_y - 4)), f"Previous valid hour missing AOD cloud contour at y={center_y}"
        assert has_grey_contour(following_aod, (next_mid_x - 3, center_y - 8, next_mid_x + 3, center_y - 4)), f"Next valid hour missing AOD cloud contour at y={center_y}"


def check_training(before, after, triple, quad, cold):
    steps_inner = (76, 77, 160, 82)
    steps_track = cold.crop(steps_inner)
    assert steps_track.getbbox() and len(steps_track.getcolors()) == 1, "Empty steps track must be a solid colour"
    track_px = steps_track.getpixel((0, 0))
    prev_pt = ring_point(75)
    today_pt = ring_point(140)
    empty_pt = ring_point(240)
    assert cold.getpixel(prev_pt) == track_px, "Empty ring must match track colour"
    prev_px = before.getpixel(prev_pt)
    today_px = before.getpixel(today_pt)
    empty_px = before.getpixel(empty_pt)
    assert empty_px == track_px, "Unfilled ring portion must match empty track"
    assert len({prev_px, today_px, empty_px}) == 3, "Expected distinct previous days, today and empty track colours on ring"
    assert after.getpixel(prev_pt) == prev_px and after.getpixel(today_pt) == today_px, "Goal rollover lost today's share on ring"
    assert has_gold(after, (180, 25, 195, 40)) and has_gold(after, (195, 25, 210, 40)), "Expected two golden goal stars"
    assert not has_gold(after, (140, 25, 179, 40)) and not has_gold(after, (211, 25, 250, 40)), "Unexpected golden marker after two goals"
    crown = (135, 24, 255, 42)
    assert ImageChops.difference(triple.crop(crown), quad.crop(crown)).getbbox(), "4x weekly goal must be visually distinct from 3x"
    assert triple.getpixel(prev_pt) == prev_px and triple.getpixel(today_pt) == today_px, "3x rollover lost ring share"
    assert quad.getpixel(prev_pt) == prev_px and quad.getpixel(today_pt) == today_px, "4x rollover lost ring share"
    row = after.crop((132, 92, 258, 93)).convert("L").tobytes()
    segments = 0
    in_seg = False
    for px in row:
        if px > 80:
            if not in_seg:
                segments += 1
                in_seg = True
        else:
            in_seg = False
    assert segments == 4, f"Expected four recovery days, found {segments}"


def check_circular_bounds(image):
    for y in range(image.height):
        for x in range(image.width):
            if sum(image.getpixel((x, y))) > 20:
                assert math.hypot(x - 194.5, y - 194.5) <= 194.5, (x, y)


def check_modes(day, following, cold):
    regions = {
        "date": (120, 100, 270, 128),
        "time": (75, 130, 315, 206),
        "stress": (135, 38, 210, 74),
        "pulse": (198, 42, 265, 72),
        "notifications": (296, 143, 360, 195),
    }
    for folder in (day, following, cold):
        for name in ("watch-screen.png", "watch-screen-aod.png"):
            image = frame(folder, name)
            check_circular_bounds(image)
            for label, box in regions.items():
                assert image.crop(box).getbbox(), (folder, name, label)

    low_stress = frame(day).crop(regions["stress"])
    high_stress = frame(following).crop(regions["stress"])
    null_stress = frame(cold).crop(regions["stress"])
    assert ImageChops.difference(low_stress, high_stress).getbbox(), "Low and high stress must differ"
    assert ImageChops.difference(low_stress, null_stress).getbbox(), "Active and missing stress must differ"

    first, second = [frame(folder, "watch-screen-aod.png").convert("L") for folder in (day, following)]
    assert not ImageChops.darker(first, second).getbbox(), "Consecutive minutes share lit pixels"


if __name__ == "__main__":
    with TemporaryDirectory() as work:
        day, following, triple, quad, cold = [Path(work) / state for state in ("day", "next", "triple", "quad", "cold")]
        capture(day, overcast, DEVICE)
        capture(following, next_minute, DEVICE)
        capture(triple, triple_goal, DEVICE)
        capture(quad, quad_goal, DEVICE)
        capture(cold, cold_start, DEVICE)
        check_forecast(frame(day), frame(following), frame(cold), frame(day, "watch-screen-aod.png"), frame(following, "watch-screen-aod.png"), frame(cold, "watch-screen-aod.png"))
        check_training(frame(day), frame(following), frame(triple), frame(quad), frame(cold))
        check_modes(day, following, cold)
