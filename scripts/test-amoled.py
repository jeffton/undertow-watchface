"""Check both display modes, goal rollover, workout ring, body zone, bezel fit and cold starts on Garmin's simulator."""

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
        .replace("self.secondModel.heartRate = 67;", "self.secondModel.heartRate = 199;")
        .replace("new DailyWeekly(24000, 24000, 10000)", "new DailyWeekly(30000, 30000, 2500)")
        .replace("self.minuteModel.bodyBattery = 88;", "self.minuteModel.bodyBattery = 100;")
        .replace("var layers = covers[i];", "var layers = [100, 100, 100];")
        .replace(
            "row[CloudForecast.ROW_INDEX] = (layers[0] << 16) | (layers[1] << 8) | layers[2];",
            "row[CloudForecast.ROW_INDEX] = i == 14 ? null : (layers[0] << 16) | (layers[1] << 8) | layers[2];",
        )
    )


def behind_no_workout(code):
    return (
        code.replace("new DailyWeekly(50, 150, 300)", "new DailyWeekly(40, 100, 300)")
        .replace("self.minuteModel.hasWorkoutToday = true;", "self.minuteModel.hasWorkoutToday = false;")
        .replace("self.secondModel.notificationCount = 2;", "self.secondModel.notificationCount = 0;")
        .replace("self.secondModel.isPhoneConnected = true;", "self.secondModel.isPhoneConnected = false;")
    )


def triple_goal(code):
    return (
        code.replace("new DailyWeekly(50, 150, 300)", "new DailyWeekly(50, 1050, 300)")
        .replace("self.secondModel.notificationCount = 2;", "self.secondModel.notificationCount = 0;")
        .replace("self.secondModel.doNotDisturb = false;", "self.secondModel.doNotDisturb = true;")
    )


def quad_goal(code):
    return code.replace("new DailyWeekly(50, 150, 300)", "new DailyWeekly(50, 1350, 300)")


def cold_start(code):
    return (
        code.replace("self.weatherModel.sun = new SunModel(55.68, 12.57);", "self.weatherModel = new WeatherModel();")
        .replace("new DailyWeekly(24000, 24000, 10000)", "new DailyWeekly(0, 0, 10000)")
        .replace("new DailyWeekly(50, 150, 300)", "new DailyWeekly(0, 0, 300)")
        .replace("self.minuteModel.hasWorkoutToday = true;", "self.minuteModel.hasWorkoutToday = false;")
        .replace("self.dayModel.weekday = 3;", "self.dayModel.weekday = 6;")
        .replace("self.minuteModel.recoveryTime = 17;", "self.minuteModel.recoveryTime = 0;")
        .replace("self.minuteModel.stress = 33;", "self.minuteModel.stress = null;")
        .replace("self.secondModel.heartRate = 67;", 'self.secondModel.heartRate = "--";')
        .replace("self.minuteModel.bodyBattery = 88;", "self.minuteModel.bodyBattery = null;")
        .replace("self.secondModel.isPhoneConnected = true;", "self.secondModel.isPhoneConnected = false;")
        .replace("self.secondModel.doNotDisturb = false;", "self.secondModel.doNotDisturb = true;")
    )


def frame(folder, name="watch-screen.png"):
    with Image.open(folder / name) as image:
        return image.convert("RGB")


def has_grey_contour(image, box, min_luma=130):
    for _, (r, g, b) in image.crop(box).getcolors(maxcolors=4096):
        if max(r, g, b) >= min_luma and max(r, g, b) - min(r, g, b) <= 30:
            return True
    return False


def ring_point(cw_deg, radius=187):
    rad = math.radians(cw_deg)
    return (int(round(195 + radius * math.sin(rad))), int(round(195 - radius * math.cos(rad))))


def has_gold(image, box):
    for _, (r, g, b) in image.crop(box).getcolors(maxcolors=4096):
        if r >= 180 and g >= 120 and b <= 90 and g - b >= 50:
            return True
    return False


def has_amber(image, box):
    for _, (r, g, b) in image.crop(box).getcolors(maxcolors=4096):
        if r >= 200 and 110 <= g <= 190 and b <= 70:
            return True
    return False


def has_crimson(image, box):
    for _, (r, g, b) in image.crop(box).getcolors(maxcolors=4096):
        if r >= 180 and g <= 110 and b <= 120:
            return True
    return False


def check_forecast(day, following, cold, day_aod, following_aod, cold_aod):
    graph = (43, 211, 349, 275)
    assert not cold.crop(graph).getbbox(), "Forecast visible with no weather"
    assert not cold_aod.crop(graph).getbbox(), "AOD forecast visible with no weather"
    for border_pt in ((195, 211), (45, 240), (345, 240), (195, 273)):
        assert day.getpixel(border_pt) == (0, 0, 0), f"Unexpected forecast frame pixel at {border_pt}: {day.getpixel(border_pt)}"
        assert day_aod.getpixel(border_pt) == (0, 0, 0), f"Unexpected AOD forecast frame pixel at {border_pt}: {day_aod.getpixel(border_pt)}"
    track = cold.getpixel(ring_point(75))
    assert track != (0, 0, 0), "Empty track pixel must be non-black"
    panel_bg = (0, 0, 0)
    assert following.getpixel((324, 265)) == panel_bg, "Forecast background must be pure OLED black"
    plot_rgb = day.crop((51, 213, 339, 269))
    for y in (10, 24, 38):
        for x in range(plot_rgb.width):
            rgb = plot_rgb.getpixel((x, y))
            assert rgb != panel_bg, f"Gap in overcast band at ({x}, {y}): {rgb}"
        for x in range(120, 200):
            r, g, b = plot_rgb.getpixel((x, y))
            assert max(r, g, b) >= 100 and max(r, g, b) - min(r, g, b) <= 25, f"Expected bright cloud pixel at ({x}, {y}): {(r, g, b)}"
    def blue_width(img, cx, y):
        return sum(1 for x in range(cx - 4, cx + 5) if img.getpixel((x, y))[2] > img.getpixel((x, y))[0] + 40)
    light_w = blue_width(day, 61, 258)
    mod_w = blue_width(day, 73, 258)
    heavy_w = blue_width(day, 97, 258)
    assert light_w == 2 and mod_w == 4 and heavy_w == 6, f"Expected 2/4/6 px rain tiers, got {light_w}/{mod_w}/{heavy_w}"
    for center_y in (223, 237, 251):
        assert has_grey_contour(day_aod, (120, center_y - 8, 200, center_y + 8)), f"Grey cloud contour missing in AOD night span at y={center_y}"
        assert has_grey_contour(day_aod, (265, center_y - 8, 335, center_y + 8)), f"Grey cloud contour missing in AOD late 24h span at y={center_y}"
    missing_mid_x = 222
    prev_mid_x = 210
    next_mid_x = 234
    for center_y in (223, 237, 251):
        assert following.getpixel((missing_mid_x, center_y)) == track, f"Missing track absent at y={center_y}"
        assert following.getpixel((missing_mid_x, center_y - 5)) == panel_bg, f"Missing hour leaked cloud fill at y={center_y}"
        assert following.getpixel((prev_mid_x, center_y - 5)) != panel_bg, f"Previous valid hour missing cloud at y={center_y}"
        assert following.getpixel((next_mid_x, center_y - 5)) != panel_bg, f"Next valid hour missing cloud at y={center_y}"
        assert not has_grey_contour(following_aod, (missing_mid_x - 3, center_y - 8, missing_mid_x + 3, center_y - 4)), f"Missing hour leaked AOD cloud contour at y={center_y}"
        assert has_grey_contour(following_aod, (prev_mid_x - 3, center_y - 8, prev_mid_x + 3, center_y - 4)), f"Previous valid hour missing AOD cloud contour at y={center_y}"
        assert has_grey_contour(following_aod, (next_mid_x - 3, center_y - 8, next_mid_x + 3, center_y - 4)), f"Next valid hour missing AOD cloud contour at y={center_y}"


def check_training(before, after, after_aod, behind, triple, quad, cold):
    track_px = cold.getpixel(ring_point(75))
    assert track_px != (0, 0, 0), "Empty ring track must be non-black"
    assert cold.getpixel((93, 82)) == track_px, "Empty steps stride cell must match track colour"

    prev_pt = ring_point(75, 187)
    weekday_seam = ring_point(360.0 / 7.0, 187)
    today_pt = ring_point(140, 187)
    empty_pt = ring_point(240, 187)

    prev_px = before.getpixel(prev_pt)
    today_px = before.getpixel(today_pt)
    empty_px = before.getpixel(empty_pt)
    assert empty_px == track_px, "Unfilled ring portion must match empty track"
    assert len({prev_px, today_px, empty_px}) == 3, "Expected distinct previous days, today and empty track colours on ring"
    assert sum(today_px) - sum(prev_px) >= 180, f"Expected strong contrast between today {today_px} and earlier days {prev_px}"
    assert before.getpixel(weekday_seam) == prev_px, "Expected smooth ring with no weekday notch"
    assert after.getpixel(prev_pt) == prev_px and after.getpixel(today_pt) == today_px, "Goal rollover lost today's share on ring"

    diamond_box = (184, 374, 206, 389)
    assert has_gold(before, diamond_box), "Expected golden workout diamond at arc tip when hasWorkoutToday is true"
    assert has_gold(after_aod, diamond_box), "Expected golden AOD workout diamond outline at arc tip"
    behind_tip_pt = ring_point(120, 187)
    behind_tip_box = (behind_tip_pt[0] - 10, behind_tip_pt[1] - 10, behind_tip_pt[0] + 10, behind_tip_pt[1] + 10)
    assert not has_gold(behind, behind_tip_box), "Unexpected workout diamond when hasWorkoutToday is false"

    pace_pt = ring_point(3 * 360.0 / 7.0, 175)
    pace_box = (pace_pt[0] - 6, pace_pt[1] - 6, pace_pt[0] + 6, pace_pt[1] + 6)
    assert ImageChops.difference(before.crop(pace_box), after.crop(pace_box)).getbbox(), "Pace pointer missing on first weekly lap"
    assert has_gold(before, pace_box), "On/ahead-of-pace pointer must turn warm gold"
    assert not has_gold(behind, pace_box), "Behind-pace pointer must stay cool grey"
    assert ImageChops.difference(behind.crop(pace_box), after.crop(pace_box)).getbbox(), "Behind-pace pointer missing on first weekly lap"

    assert not has_gold(before, (140, 18, 250, 34)), "First weekly lap should have a clean crown with no wings or stars"
    assert has_gold(after, (180, 18, 195, 34)) and has_gold(after, (195, 18, 210, 34)), "Expected two golden goal stars"
    assert not has_gold(after, (140, 18, 179, 34)) and not has_gold(after, (211, 18, 250, 34)), "Unexpected golden marker after two goals"
    crown = (140, 18, 250, 35)
    assert ImageChops.difference(triple.crop(crown), quad.crop(crown)).getbbox(), "4x weekly goal must be visually distinct from 3x"
    assert triple.getpixel(prev_pt) == prev_px and triple.getpixel(today_pt) == today_px, "3x rollover lost ring share"
    assert quad.getpixel(prev_pt) == prev_px and quad.getpixel(today_pt) == today_px, "4x rollover lost ring share"

    cx, cy = 269, 52
    dial_box = (cx - 13, cy - 13, cx + 14, cy + 14)
    assert not cold.crop(dial_box).getbbox(), "0h recovery must hide the dial"
    for deg in (45, 135, 225):
        rad = math.radians(deg)
        px = int(round(cx - 1 + 10 * math.sin(rad)))
        py = int(round(cy - 1 - 10 * math.cos(rad)))
        r, g, b = before.getpixel((px, py))
        assert r >= 190 and g >= 130 and b <= 100, f"Expected gold 17h recovery arc at {deg}° ({(px, py)}), got {(r, g, b)}"
    for deg in (45, 135, 225, 315):
        rad = math.radians(deg)
        px = int(round(cx - 1 + 10 * math.sin(rad)))
        py = int(round(cy - 1 - 10 * math.cos(rad)))
        r, g, b = after.getpixel((px, py))
        assert r >= 180 and g <= 110 and b <= 120, f"Expected crimson 96h recovery arc in quadrant {deg}° at {(px, py)}, got {(r, g, b)}"
    for deg in (0, 90, 180, 270):
        rad = math.radians(deg)
        px = int(round(cx - 1 + 10 * math.sin(rad)))
        py = int(round(cy - 1 - 10 * math.cos(rad)))
        assert sum(after.getpixel((px, py))) < 140, f"Expected dark 24h divider tick at {deg}° ({(px, py)}), got {after.getpixel((px, py))}"
    for deg in (45, 135, 225, 315):
        rad = math.radians(deg)
        px = int(round(cx + 11 * math.sin(rad)))
        py = int(round(cy - 11 * math.cos(rad)))
        assert has_crimson(after_aod, (px - 2, py - 2, px + 3, py + 3)), f"Expected crimson AOD recovery arc at {deg}°"
    for deg in (0, 90, 180, 270):
        rad = math.radians(deg)
        px = int(round(cx + 11 * math.sin(rad)))
        py = int(round(cy - 11 * math.cos(rad)))
        assert not has_crimson(after_aod, (px - 1, py - 1, px + 2, py + 2)), f"Expected dark AOD 24h divider at {deg}°"


def check_circular_bounds(image):
    for y in range(image.height):
        for x in range(image.width):
            if sum(image.getpixel((x, y))) > 20:
                assert math.hypot(x - 194.5, y - 194.5) <= 194.5, (x, y)


def check_body_spacing(image, recovery_visible):
    for gap in ((70, 72, 83, 96), (152, 74, 171, 97), (221, 74, 239, 97), (312, 74, 326, 94), (235, 44, 251, 61), (285, 44, 295, 61)):
        assert not image.crop(gap).getbbox(), f"Body instrument encroaches on a gap at {gap}"

    shoe_box = (98, 94, 136, 122)
    bolt_box = (260, 93, 287, 127)
    shoe_bounds = image.crop(shoe_box).getbbox()
    bolt_bounds = image.crop(bolt_box).getbbox()
    assert shoe_bounds is not None, "Steps sneaker missing beneath steps bar"
    assert bolt_bounds is not None, "Body Battery bolt missing beneath bar"
    shoe_cx = shoe_box[0] + (shoe_bounds[0] + shoe_bounds[2]) / 2
    bolt_cx = bolt_box[0] + (bolt_bounds[0] + bolt_bounds[2]) / 2
    assert abs(shoe_cx - 116.5) <= 2.5, f"Steps sneaker off-center: {shoe_cx}"
    assert abs(bolt_cx - 273.5) <= 2.5, f"Body Battery bolt off-center: {bolt_cx}"
    dial = image.crop((253, 37, 284, 67))
    assert bool(dial.getbbox()) == recovery_visible, "Recovery must be on the right, and hidden at 0h"


def check_modes(day, following, behind, triple, cold):
    regions = {
        "date": (120, 102, 270, 130),
        "time": (75, 131, 315, 207),
        "stress": (151, 34, 239, 70),
        "pulse": (171, 72, 222, 97),
        "notifications": (296, 143, 360, 195),
    }
    for folder in (day, following, cold):
        for name in ("watch-screen.png", "watch-screen-aod.png"):
            image = frame(folder, name)
            check_circular_bounds(image)
            check_body_spacing(image, folder != cold)
            for label, box in regions.items():
                assert image.crop(box).getbbox(), (folder, name, label)
            for label in ("stress", "pulse"):
                box = regions[label]
                left, _, right, _ = image.crop(box).getbbox()
                center = box[0] + (left + right) / 2
                assert abs(center - 195) <= 4, (folder, name, label, center)

    for border_pt in ((195, 102), (142, 117), (248, 117)):
        assert frame(day).getpixel(border_pt) == (0, 0, 0), f"Unexpected date border pixel at {border_pt}"
        assert frame(day, "watch-screen-aod.png").getpixel(border_pt) == (0, 0, 0), f"Unexpected AOD date border pixel at {border_pt}"

    battery_box = (32, 146, 58, 190)
    for folder in (day, following, cold):
        active = frame(folder)
        batt_bbox = active.crop(battery_box).getbbox()
        assert batt_bbox is not None, (folder, "missing watch battery")
        batt_w = batt_bbox[2] - batt_bbox[0]
        batt_h = batt_bbox[3] - batt_bbox[1]
        assert batt_h > batt_w and batt_w <= 14 and batt_h <= 26, f"Expected compact vertical watch battery, got {batt_w}x{batt_h}"
        outline_px = active.getpixel((40, 158))
        assert min(outline_px) >= 180, f"Expected bright visible battery outline, got {outline_px}"
        fill_px = active.getpixel((46, 173))
        assert fill_px[2] > fill_px[0] + 40, f"Expected distinct sea-blue watch battery fill, got {fill_px}"
        assert not frame(folder, "watch-screen-aod.png").crop(battery_box).getbbox(), (folder, "watch battery visible in AOD")
        steps_shell = active.getpixel((90, 72))
        assert active.getpixel((84, 72)) == (0, 0, 0), f"Expected slanted steps top-left corner, got {active.getpixel((84, 72))}"
        bb_shell = active.getpixel((241, 72))
        bb_nub = active.getpixel((307, 81))
        assert min(steps_shell) >= 180, f"Expected bright visible steps outline, got {steps_shell}"
        assert min(bb_shell) >= 180, f"Expected bright visible Body Battery outline, got {bb_shell}"
        assert min(bb_nub) >= 180, f"Expected bright visible Body Battery terminal, got {bb_nub}"
        aod = frame(folder, "watch-screen-aod.png")
        assert aod.crop((87, 74, 149, 76)).getbbox(), (folder, "missing AOD steps top frame")
        assert aod.crop((241, 74, 306, 76)).getbbox(), (folder, "missing AOD Body Battery top frame")
        offline_box = (315, 118, 339, 142)
        bubble_inner = (315, 157, 340, 173)
        if folder == cold:
            sat_pace_pt = ring_point(6 * 360.0 / 7.0, 175)
            sat_pace_box = (sat_pace_pt[0] - 6, sat_pace_pt[1] - 6, sat_pace_pt[0] + 6, sat_pace_pt[1] + 6)
            assert active.crop(sat_pace_box).getbbox(), "Expected Saturday pace pointer on ring"
            assert aod.crop(sat_pace_box).getbbox(), "Expected Saturday pace pointer in AOD"
            assert has_amber(active, offline_box), "Expected amber phone-offline icon above bubble when disconnected"
            assert has_amber(aod, offline_box), "Expected amber phone-offline icon in AOD when disconnected"
            assert not active.crop(bubble_inner).getbbox(), "Expected empty dashed DND bubble with no interior fill or text"
            assert not aod.crop(bubble_inner).getbbox(), "Expected empty dashed DND bubble in AOD"
            dnd_lit = [
                max(rgb)
                for count, rgb in active.crop((300, 146, 358, 194)).getcolors(maxcolors=4096)
                if max(rgb) >= 60
                for _ in range(count)
            ]
            assert dnd_lit, "Expected visible DND outline pixels"
            dnd_avg = sum(dnd_lit) / len(dnd_lit)
            assert 90 <= dnd_avg <= 165 and max(dnd_lit) <= 205, f"Expected toned-down DND outline, got avg={dnd_avg:.1f}, max={max(dnd_lit)}"
        else:
            assert not active.crop(offline_box).getbbox(), "Unexpected phone-offline icon when connected"
            assert not aod.crop(offline_box).getbbox(), "Unexpected AOD phone-offline icon when connected"
            assert active.crop(bubble_inner).getbbox(), "Expected filled notification bubble when not in DND"

    for name in ("watch-screen.png", "watch-screen-aod.png"):
        zero_offline = frame(behind, name)
        assert not zero_offline.crop(regions["notifications"]).getbbox(), (name, "Notification bubble must be hidden at 0 when not in DND")
        assert has_amber(zero_offline, (315, 118, 339, 142)), (name, "Phone-offline icon must stay visible when bubble is hidden at 0")

        dnd_zero = frame(triple, name)
        dnd_nonzero = frame(cold, name)
        assert dnd_zero.crop(regions["notifications"]).getbbox(), (name, "DND bubble must remain visible at 0")
        assert not dnd_zero.crop((315, 157, 340, 173)).getbbox(), (name, "DND bubble must stay empty at 0")
        assert not dnd_zero.crop((315, 118, 339, 142)).getbbox(), (name, "Unexpected phone-offline icon when connected in DND")
        assert not ImageChops.difference(
            dnd_zero.crop(regions["notifications"]),
            dnd_nonzero.crop(regions["notifications"]),
        ).getbbox(), (name, "DND bubble must render identically regardless of notification count")

    low_stress = frame(day).crop(regions["stress"])
    high_stress = frame(following).crop(regions["stress"])
    null_stress = frame(cold).crop(regions["stress"])
    assert ImageChops.difference(low_stress, high_stress).getbbox(), "Low and high stress must differ"
    assert ImageChops.difference(low_stress, null_stress).getbbox(), "Active and missing stress must differ"

    first, second = [frame(folder, "watch-screen-aod.png").convert("L") for folder in (day, following)]
    assert not ImageChops.darker(first, second).getbbox(), "Consecutive minutes share lit pixels"


if __name__ == "__main__":
    with TemporaryDirectory() as work:
        day, following, behind, triple, quad, cold = [
            Path(work) / state for state in ("day", "next", "behind", "triple", "quad", "cold")
        ]
        capture(day, overcast, DEVICE)
        capture(following, next_minute, DEVICE)
        capture(behind, behind_no_workout, DEVICE)
        capture(triple, triple_goal, DEVICE)
        capture(quad, quad_goal, DEVICE)
        capture(cold, cold_start, DEVICE)
        check_forecast(
            frame(day),
            frame(following),
            frame(cold),
            frame(day, "watch-screen-aod.png"),
            frame(following, "watch-screen-aod.png"),
            frame(cold, "watch-screen-aod.png"),
        )
        check_training(frame(day), frame(following), frame(following, "watch-screen-aod.png"), frame(behind), frame(triple), frame(quad), frame(cold))
        check_modes(day, following, behind, triple, cold)
