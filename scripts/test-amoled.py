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


def check_forecast(day, following, cold):
    graph = (33, 210, 357, 259)
    assert not cold.crop(graph).getbbox(), "Forecast visible with no weather"
    plot = day.crop(graph).convert("L")
    for y in (7, 22, 37):
        assert min(plot.crop((0, y, plot.width, y + 1)).tobytes()) > 0, f"Gap in overcast band at y={y}"

    track = cold.getpixel((130, 340))
    assert track != (0, 0, 0), "Empty track pixel must be non-black"
    missing_mid_x = 257
    prev_mid_x = 230
    next_mid_x = 284
    for center_y in (217, 232, 247):
        assert following.getpixel((missing_mid_x, center_y)) == track, f"Missing track absent at y={center_y}"
        assert following.getpixel((missing_mid_x, center_y - 5)) == (0, 0, 0), f"Missing hour leaked cloud fill at y={center_y}"
        assert following.getpixel((prev_mid_x, center_y - 5)) != (0, 0, 0), f"Previous valid hour missing cloud at y={center_y}"
        assert following.getpixel((next_mid_x, center_y - 5)) != (0, 0, 0), f"Next valid hour missing cloud at y={center_y}"


def check_training(before, after, cold):
    steps_inner = (70, 97, 154, 100)
    minutes_inner = (126, 338, 264, 346)
    steps_track = cold.crop(steps_inner)
    minutes_track = cold.crop(minutes_inner)
    assert steps_track.getbbox() and len(steps_track.getcolors()) == 1, "Empty steps track must be a solid colour"
    assert minutes_track.getbbox() and len(minutes_track.getcolors()) == 1, "Empty minutes track must be a solid colour"
    colors = {rgb for _, rgb in before.crop(minutes_inner).getcolors()}
    assert len(colors - {(0, 0, 0)}) == 3, "Expected previous days, today and the empty track"
    difference = ImageChops.difference(before.crop((117, 335, 273, 349)), after.crop((117, 335, 273, 349)))
    assert not difference.getbbox(), "Goal rollover lost today's share"
    stars = after.crop((117, 320, 273, 334))
    assert stars.crop((0, 0, 14, 14)).getbbox() and stars.crop((15, 0, 29, 14)).getbbox()
    assert not stars.crop((30, 0, 156, 14)).getbbox(), "Unexpected marker after two goals"
    recovery = after.crop((120, 358, 270, 359)).convert("L")
    assert len(recovery.tobytes().split(b"\x00" * 4)) == 4, "Expected four recovery days"


def check_circular_bounds(image):
    for y in range(image.height):
        for x in range(image.width):
            if sum(image.getpixel((x, y))) > 20:
                assert math.hypot(x - 194.5, y - 194.5) <= 194.5, (x, y)


def check_modes(day, following, cold):
    regions = {
        "date": (130, 18, 260, 50),
        "time": (80, 110, 310, 202),
        "stress": (200, 56, 270, 90),
        "pulse": (268, 56, 332, 90),
        "notifications": (318, 144, 374, 194),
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
        day, following, cold = [Path(work) / state for state in ("day", "next", "cold")]
        capture(day, overcast, DEVICE)
        capture(following, next_minute, DEVICE)
        capture(cold, cold_start, DEVICE)
        check_forecast(frame(day), frame(following), frame(cold))
        check_training(frame(day), frame(following), frame(cold))
        check_modes(day, following, cold)
