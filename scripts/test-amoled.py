"""Check both display modes, goal rollover, workout ring, body zone, bezel fit and cold starts on Garmin's simulator."""

import math
from pathlib import Path
from tempfile import TemporaryDirectory

from PIL import Image, ImageChops

from simulator import capture

DEVICE = "instinct3amoled45mm"


def overcast(code):
    return (
        code.replace("var layers = covers[i];", "var layers = [100, 100, 100];")
        .replace('self.weatherModel.condition = "fog";', 'self.weatherModel.condition = "heavy clouds";')
        .replace("= rain[i];", "= (i == 0 || i == 24) ? 90 : (i == 17 || i == 18) ? 100 : rain[i];")
        .replace("= rainAmount[i];", "= (i == 0 || i == 24) ? 3.0 : i == 17 ? 0.2 : i == 18 ? 1.5 : rainAmount[i];")
    )


def next_minute(code):
    return (
        code.replace("self.demoMinute = 10;", "self.demoMinute = 11;")
        .replace('self.weatherModel.condition = "fog";', 'self.weatherModel.condition = "heavy clouds";')
        .replace("new DailyWeekly(50, 150, 300)", "new DailyWeekly(50, 750, 300)")
        .replace("self.minuteModel.recoveryTime = 17;", "self.minuteModel.recoveryTime = 96;")
        .replace("self.minuteModel.stress = 33;", "self.minuteModel.stress = 88;")
        .replace("self.secondModel.heartRate = 67;", "self.secondModel.heartRate = 199;")
        .replace("new DailyWeekly(24000, 24000, 10000)", "new DailyWeekly(30000, 30000, 2500)")
        .replace("self.minuteModel.bodyBattery = 88;", "self.minuteModel.bodyBattery = 100;")
        .replace("self.secondModel.battery = 50;", "self.secondModel.battery = 100;")
        .replace("var layers = covers[i];", "var layers = [100, 100, 100];")
        .replace(
            "row[CloudForecast.ROW_INDEX] = (layers[0] << 16) | (layers[1] << 8) | layers[2];",
            "row[CloudForecast.ROW_INDEX] = i == 14 ? null : (layers[0] << 16) | (layers[1] << 8) | layers[2];",
        )
        .replace(
            "row[CloudForecast.WIND_SPEED_INDEX] = windSpeed[i];",
            "row[CloudForecast.WIND_SPEED_INDEX] = (i == 13 || i == 14 || i == 16) ? null : windSpeed[i];",
        )
        .replace(
            "row[CloudForecast.WIND_DIRECTION_INDEX] = windDirection[i];",
            "row[CloudForecast.WIND_DIRECTION_INDEX] = (i == 13 || i == 14 || i == 19) ? null : windDirection[i];",
        )
    )


def low_battery(code):
    return code.replace("self.secondModel.battery = 50;", "self.secondModel.battery = 1;")


def late_hour(code):
    return overcast(code).replace("self.demoMinute = 10;", "self.demoMinute = 58;")


def behind_no_workout(code):
    return (
        code.replace("self.demoHour = 10;", "self.demoHour = 9;")
        .replace("new DailyWeekly(50, 150, 300)", "new DailyWeekly(40, 100, 300)")
        .replace("self.minuteModel.hasWorkoutToday = true;", "self.minuteModel.hasWorkoutToday = false;")
        .replace("self.secondModel.notificationCount = 2;", "self.secondModel.notificationCount = 0;")
        .replace("self.secondModel.isPhoneConnected = true;", "self.secondModel.isPhoneConnected = false;")
        .replace('self.weatherModel.windSpeed = "8";', 'self.weatherModel.windSpeed = "17";')
        .replace("self.weatherModel.windSpeedValue = 8;", "self.weatherModel.windSpeedValue = 17;")
        .replace("self.weatherModel.uvIndex = 10;", "self.weatherModel.uvIndex = 0;")
        .replace("self.secondModel.battery = 50;", "self.secondModel.battery = 22;")
    )


def triple_goal(code):
    return (
        code.replace("new DailyWeekly(50, 150, 300)", "new DailyWeekly(50, 1050, 300)")
        .replace("self.secondModel.notificationCount = 2;", "self.secondModel.notificationCount = 0;")
        .replace("self.secondModel.doNotDisturb = false;", "self.secondModel.doNotDisturb = true;")
        .replace("self.secondModel.battery = 50;", "self.secondModel.battery = 12;")
    )


def quad_goal(code):
    return (
        code.replace("self.demoSecond = 42;", "self.demoSecond = 44;")
        .replace("self.secondModel.notificationCount = 2;", "self.secondModel.notificationCount = 99;")
        .replace("new DailyWeekly(50, 150, 300)", "new DailyWeekly(50, 1350, 300)")
        .replace("self.secondModel.alarm = true;", "self.secondModel.alarm = false;")
        .replace("self.secondModel.isPhoneConnected = true;", "self.secondModel.isPhoneConnected = false;")
        .replace('self.weatherModel.windSpeed = "8";', 'self.weatherModel.windSpeed = "-";')
        .replace("self.weatherModel.windSpeedValue = 8;", "self.weatherModel.windSpeedValue = null;")
    )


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
        .replace("self.secondModel.battery = 50;", "self.secondModel.battery = 0;")
    )


def wide_thursday(code):
    return (
        code.replace("DEMO_DAY_UTC as Number = 1791936000;", "DEMO_DAY_UTC as Number = 1781913600;")
        .replace("self.dayModel.weekday = 3;", "self.dayModel.weekday = 4;")
        .replace("self.weatherModel.uvIndex = 10;", "self.weatherModel.uvIndex = 11;")
        .replace("new SunModel(55.68, 12.57)", "new SunModel(55.68, 11.75)")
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


def has_sea(image, box):
    for _, (r, g, b) in image.crop(box).getcolors(maxcolors=4096):
        if b >= 150 and b - r >= 40:
            return True
    return False


def has_magenta(image, box):
    for _, (r, g, b) in image.crop(box).getcolors(maxcolors=4096):
        if r >= 180 and g <= 140 and b >= 140:
            return True
    return False


def has_green(image, box):
    for _, (r, g, b) in image.crop(box).getcolors(maxcolors=4096):
        if g >= 170 and g - b >= 50 and r <= 190:
            return True
    return False


def has_plum(image, box):
    for _, (r, g, b) in image.crop(box).getcolors(maxcolors=4096):
        if r >= 165 and g <= 85 and 85 <= b <= 130:
            return True
    return False


def check_forecast(day, following, cold, day_aod, following_aod, cold_aod, late, late_aod):
    graph = (43, 210, 349, 282)
    assert not cold.crop(graph).getbbox(), "Forecast visible with no weather"
    assert not cold_aod.crop(graph).getbbox(), "AOD forecast visible with no weather"
    for border_pt in ((195, 208), (45, 237), (345, 237), (195, 281)):
        assert day.getpixel(border_pt) == (0, 0, 0), f"Unexpected forecast frame pixel at {border_pt}: {day.getpixel(border_pt)}"
        assert day_aod.getpixel(border_pt) == (0, 0, 0), f"Unexpected AOD forecast frame pixel at {border_pt}: {day_aod.getpixel(border_pt)}"
    track = cold.getpixel(ring_point(75))
    assert track != (0, 0, 0), "Empty track pixel must be non-black"
    panel_bg = (0, 0, 0)
    assert not day.crop((51, 281, 339, 282)).getbbox(), "Expected pure black breathing gap between wind arrows and weather row"
    plot_rgb = day.crop((51, 210, 339, 266))
    for y in (10, 25, 40):
        for x in range(plot_rgb.width):
            rgb = plot_rgb.getpixel((x, y))
            assert rgb != panel_bg, f"Gap in overcast band at ({x}, {y}): {rgb}"
        for x in range(120, 200):
            r, g, b = plot_rgb.getpixel((x, y))
            assert max(r, g, b) >= 100 and max(r, g, b) - min(r, g, b) <= 25, f"Expected bright cloud pixel at ({x}, {y}): {(r, g, b)}"
    def blue_width(img, cx, y):
        return sum(1 for x in range(cx - 4, cx + 5) if img.getpixel((x, y))[2] > img.getpixel((x, y))[0] + 40)
    light_w = blue_width(day, 63, 255)
    mod_w = blue_width(day, 75, 255)
    heavy_w = blue_width(day, 99, 255)
    assert light_w == 2 and mod_w == 4 and heavy_w == 6, f"Expected 2/4/6 px rain tiers, got {light_w}/{mod_w}/{heavy_w}"
    assert blue_width(day, 51, 255) == 6, "Current hour's heavy rain missing from the left edge"
    assert blue_width(day_aod, 51, 254) + blue_width(day_aod, 51, 255) > 0, "Current rain missing in AOD"
    for image in (day, day_aod):
        for x in (255, 267):
            assert blue_width(image, x, 217) + blue_width(image, x, 218) > 0, "100% rain missing at full height"
            assert blue_width(image, x, 255) + blue_width(image, x, 256) > 0, "Rain bar missing at base"
        assert blue_width(image, 231, 255) == 0, "Dry hour got a rain marker"
    assert blue_width(day, 339, 255) == 0, "Rain after the 24-hour window leaked into the plot"
    assert not ImageChops.difference(day.crop(graph), late.crop(graph)).getbbox(), "Active plot moved within an hour"
    assert not ImageChops.difference(day_aod.crop(graph), late_aod.crop(graph)).getbbox(), "AOD plot moved within an hour"
    for center_y in (220, 235, 250):
        for y in range(center_y - 7, center_y + 7):
            assert min(day.getpixel((180, y))) >= 100, f"Overcast band too thin at y={y}"
        assert 0 < max(day.getpixel((180, center_y + 7))) < 20, f"Missing dark cloud edge at y={center_y + 7}"
        assert has_grey_contour(day_aod, (120, center_y - 8, 200, center_y + 8)), f"Grey cloud contour missing in AOD night span at y={center_y}"
        assert has_grey_contour(day_aod, (265, center_y - 8, 335, center_y + 8)), f"Grey cloud contour missing in AOD late 24h span at y={center_y}"

    assert has_crimson(day, (120, 260, 134, 268)), "Expected crimson kuling wind bar in strong afternoon hours"
    assert day.getpixel((125, 266)) != panel_bg, "Expected tall strong-wind bar at y=266"
    assert day.getpixel((222, 266)) == panel_bg, "Expected slim calm-wind bar to leave y=266 black"
    assert day.getpixel((222, 261)) != panel_bg, "Expected calm-wind bar lit at y=261"

    arrow_xs = [51 + 18 + k * 36 for k in range(8)]
    for k, ax in enumerate(arrow_xs):
        box = (ax - 6, 268, ax + 7, 281)
        assert day.crop(box).getbbox(), f"Missing active wind arrow {k} at x={ax}"
        assert day_aod.crop(box).getbbox(), f"Missing AOD wind arrow {k} at x={ax}"
        if k in (4, 6):
            assert not following.crop(box).getbbox(), f"Missing-direction arrow {k} leaked in active"
            assert not following_aod.crop(box).getbbox(), f"Missing-direction arrow {k} leaked in AOD"
        else:
            assert following.crop(box).getbbox(), f"Expected active wind arrow {k} in following"
            assert following_aod.crop(box).getbbox(), f"Expected AOD wind arrow {k} in following"

    assert day.crop((243, 273, 246, 276)).getbbox(), "Expected 90° wind arrow tip pointing west (left)"
    assert not day.crop((253, 273, 256, 276)).getbbox(), "90° wind arrow must not point east (right)"
    assert day.crop((106, 268, 109, 271)).getbbox(), "Expected 205° wind arrow tip pointing north-northeast"
    assert not day.crop((101, 277, 104, 280)).getbbox(), "205° wind arrow must not point south-southwest"

    assert not following.crop((243, 260, 250, 268)).getbbox(), "Speed-only null hour leaked active wind bar"
    assert has_grey_contour(following, (243, 268, 256, 281), min_luma=160), "Speed-only null arrow must fall back to neutral pearl"
    assert following.crop((280, 260, 287, 268)).getbbox(), "Direction-only null hour must still draw active wind bar"

    missing_mid_x = 225
    prev_mid_x = 211
    next_mid_x = 237
    assert not following.crop((missing_mid_x - 3, 260, missing_mid_x + 4, 268)).getbbox(), "Missing wind hour leaked active wind bar"
    assert not following_aod.crop((missing_mid_x - 3, 260, missing_mid_x + 4, 268)).getbbox(), "Missing wind hour leaked AOD wind contour"
    assert following.crop((next_mid_x - 3, 260, next_mid_x + 4, 268)).getbbox(), "Valid wind hour after gap missing active bar"
    assert following_aod.crop((next_mid_x - 3, 260, next_mid_x + 4, 268)).getbbox(), "Valid wind hour after gap missing AOD contour"
    for center_y in (220, 235, 250):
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
    assert cold.getpixel((93, 88)) == track_px, "Empty steps stride cell must match track colour"

    prev_pt = ring_point(75, 187)
    weekday_seam = ring_point(360.0 / 7.0, 187)
    today_pt = ring_point(140, 187)
    empty_pt = ring_point(240, 187)

    prev_px = before.getpixel(prev_pt)
    today_px = before.getpixel(today_pt)
    empty_px = before.getpixel(empty_pt)
    assert empty_px == track_px, "Unfilled ring portion must match empty track"
    assert len({prev_px, today_px, empty_px}) == 3, "Expected distinct previous days, today and empty track colours on ring"
    assert sum(prev_px) - sum(track_px) >= 160, f"Expected readable contrast between earlier days {prev_px} and empty track {track_px}"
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

    cx, cy = 269, 57
    dial_box = (cx - 17, cy - 17, cx + 18, cy + 18)
    assert not cold.crop(dial_box).getbbox(), "0h recovery must hide the dial"
    center_rgb = before.getpixel((cx - 5, cy - 1))
    assert min(center_rgb) >= 180, f"Expected bright cream recovery center, got {center_rgb}"
    for deg in (45, 135, 225):
        rad = math.radians(deg)
        px = int(round(cx - 1 + 11 * math.sin(rad)))
        py = int(round(cy - 1 - 11 * math.cos(rad)))
        r, g, b = before.getpixel((px, py))
        assert r >= 190 and g >= 130 and b <= 100, f"Expected gold 17h recovery arc at {deg}° ({(px, py)}), got {(r, g, b)}"
    for deg in (45, 135, 225, 315):
        rad = math.radians(deg)
        px = int(round(cx - 1 + 11 * math.sin(rad)))
        py = int(round(cy - 1 - 11 * math.cos(rad)))
        r, g, b = after.getpixel((px, py))
        assert r >= 180 and g <= 110 and b <= 120, f"Expected crimson 96h recovery arc in quadrant {deg}° at {(px, py)}, got {(r, g, b)}"
    for deg in (0, 90, 180, 270):
        rad = math.radians(deg)
        px = int(round(cx - 1 + 11 * math.sin(rad)))
        py = int(round(cy - 1 - 11 * math.cos(rad)))
        assert sum(after.getpixel((px, py))) < 140, f"Expected dark 24h divider tick at {deg}° ({(px, py)}), got {after.getpixel((px, py))}"
    for deg in (45, 135, 225, 315):
        rad = math.radians(deg)
        px = int(round(cx + 12 * math.sin(rad)))
        py = int(round(cy - 12 * math.cos(rad)))
        assert has_crimson(after_aod, (px - 2, py - 2, px + 3, py + 3)), f"Expected crimson AOD recovery arc at {deg}°"
    for deg in (0, 90, 180, 270):
        rad = math.radians(deg)
        px = int(round(cx + 12 * math.sin(rad)))
        py = int(round(cy - 12 * math.cos(rad)))
        assert not has_crimson(after_aod, (px - 1, py - 1, px + 2, py + 2)), f"Expected dark AOD 24h divider at {deg}°"


def check_circular_bounds(image):
    for y in range(image.height):
        for x in range(image.width):
            if sum(image.getpixel((x, y))) > 20:
                assert math.hypot(x - 194.5, y - 194.5) <= 194.5, (x, y)


def check_body_spacing(image, recovery_visible):
    for gap in ((70, 78, 83, 102), (152, 80, 171, 103), (221, 80, 239, 103), (312, 80, 326, 100), (235, 50, 251, 67), (287, 50, 295, 67)):
        assert not image.crop(gap).getbbox(), f"Body instrument encroaches on a gap at {gap}"

    shoe_box = (98, 100, 136, 128)
    bolt_box = (260, 99, 287, 133)
    shoe_bounds = image.crop(shoe_box).getbbox()
    bolt_bounds = image.crop(bolt_box).getbbox()
    assert shoe_bounds is not None, "Steps sneaker missing beneath steps bar"
    assert bolt_bounds is not None, "Body Battery bolt missing beneath bar"
    shoe_cx = shoe_box[0] + (shoe_bounds[0] + shoe_bounds[2]) / 2
    bolt_cx = bolt_box[0] + (bolt_bounds[0] + bolt_bounds[2]) / 2
    assert abs(shoe_cx - 116.5) <= 2.5, f"Steps sneaker off-center: {shoe_cx}"
    assert abs(bolt_cx - 273.5) <= 2.5, f"Body Battery bolt off-center: {bolt_cx}"
    dial = image.crop((253, 43, 284, 73))
    assert bool(dial.getbbox()) == recovery_visible, "Recovery must be on the right, and hidden at 0h"


def bright_top(image, box):
    bright = image.crop(box).convert("L").point(lambda luma: 255 if luma >= 90 else 0).getbbox()
    assert bright, (box, "Missing visible shape")
    return box[1] + bright[1]


def bright_bottom(image, box):
    bright = image.crop(box).convert("L").point(lambda luma: 255 if luma >= 90 else 0).getbbox()
    assert bright, (box, "Missing visible shape")
    return box[1] + bright[3]


def check_notifications(day, following, behind, triple, quad, cold):
    bubble_body = (298, 135, 360, 177)
    bubble_tail = (305, 177, 328, 183)
    bubble_inner = (314, 147, 344, 166)
    offline_box = (328, 179, 358, 204)
    clock_top_band = (100, 135, 282, 150)
    clock_bottom_band = (100, 188, 282, 204)
    for name in ("watch-screen.png", "watch-screen-aod.png"):
        day_img, next_img, hidden, dnd_zero, wide, dnd_offline = [
            frame(folder, name) for folder in (day, following, behind, triple, quad, cold)
        ]
        for image in (day_img, next_img, dnd_zero, wide, dnd_offline):
            assert abs(bright_top(image, bubble_body) - bright_top(image, clock_top_band)) <= 1, (
                name, "Bubble must align with the visible clock top"
            )
            assert image.crop((308, 177, 327, 183)).getbbox(), (name, "Missing bottom-left tail")
            assert not image.crop((329, 177, 358, 180)).getbbox(), (name, "Missing gap between bubble body and offline icon")
            assert not image.crop((360, 138, 366, 209)).getbbox(), (name, "Missing gap to the outer ring")
        assert not any(hidden.crop(box).getbbox() for box in (bubble_body, bubble_tail)), (
            name, "Notification bubble must be hidden at 0 when not in DND"
        )
        for image in (hidden, wide, dnd_offline):
            assert has_amber(image, offline_box), (name, "Missing disconnected signal icon beside the seconds")
            assert abs(bright_bottom(image, offline_box) - bright_bottom(image, clock_bottom_band)) <= (1 if name == "watch-screen.png" else 3), (
                name, "Offline icon must bottom-align with the clock",
                bright_bottom(image, offline_box), bright_bottom(image, clock_bottom_band),
            )
            assert not image.crop((322, 186, 328, 204)).getbbox(), (name, "Missing gap from the seconds to the offline icon")
            assert not image.crop((328, 204, 358, 209)).getbbox(), (name, "Missing gap from the offline icon to the plot")
        for image in (day_img, next_img, dnd_zero):
            assert not image.crop(offline_box).getbbox(), (name, "Unexpected connected offline icon")
            assert not image.crop((333, 177, 356, 186)).getbbox(), (name, "Unexpected bottom-right tail")
        assert not dnd_zero.crop(bubble_inner).getbbox(), (name, "DND bubble must stay empty")
        for box in (bubble_body, bubble_tail):
            assert not ImageChops.difference(dnd_zero.crop(box), dnd_offline.crop(box)).getbbox(), (
                name, "DND bubble must render identically regardless of count and phone status"
            )
        for box in ((316, 149, 328, 164), (330, 149, 342, 164)):
            darkest, brightest = wide.crop(box).convert("L").getextrema()
            assert brightest >= 140, (name, "Missing active bubble fill or AOD digit")
            if name == "watch-screen.png":
                assert darkest <= 115, (name, "Missing dark digit in notification count 99")
        if name == "watch-screen.png":
            dnd_lit = [
                max(rgb)
                for box in (bubble_body, bubble_tail)
                for count, rgb in dnd_offline.crop(box).getcolors(maxcolors=4096)
                if max(rgb) >= 60
                for _ in range(count)
            ]
            assert dnd_lit, "Expected visible DND outline pixels"
            dnd_avg = sum(dnd_lit) / len(dnd_lit)
            assert 90 <= dnd_avg <= 165 and max(dnd_lit) <= 205, f"Expected toned-down DND outline, got avg={dnd_avg:.1f}, max={max(dnd_lit)}"


def check_modes(day, following, behind, triple, quad, cold, wide_thu, low):
    regions = {
        "date": (120, 106, 270, 134),
        "time": (100, 135, 318, 211),
        "stress": (151, 40, 239, 76),
        "pulse": (171, 78, 222, 103),
    }
    for folder in (day, following, cold, wide_thu):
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

    for border_pt in ((195, 106), (142, 121), (248, 121)):
        assert frame(day).getpixel(border_pt) == (0, 0, 0), f"Unexpected date border pixel at {border_pt}"
        assert frame(day, "watch-screen-aod.png").getpixel(border_pt) == (0, 0, 0), f"Unexpected AOD date border pixel at {border_pt}"

    alarm_box = (34, 150, 58, 172)
    battery_box = (32, 174, 58, 208)
    battery_specs = (
        (day, True, "sea", 190),
        (following, True, "sea", 182),
        (behind, True, "amber", 195),
        (triple, True, "crimson", 197),
        (quad, False, "sea", 190),
        (cold, True, "empty", 199),
        (low, True, "low1", 198),
    )
    for folder, alarm_on, tier, fill_top in battery_specs:
        active = frame(folder)
        aod = frame(folder, "watch-screen-aod.png")
        if alarm_on:
            alarm_bbox = active.crop(alarm_box).getbbox()
            assert alarm_bbox is not None, (folder, "missing alarm bell above battery")
            assert has_amber(active, alarm_box), (folder, "expected golden alarm bell above battery")
            assert has_amber(aod, alarm_box), (folder, "expected golden AOD alarm bell above battery")
            alarm_cx = alarm_box[0] + (alarm_bbox[0] + alarm_bbox[2] - 1) / 2
            assert abs(alarm_cx - 45.5) <= 1.5, (folder, f"Alarm bell off-center above battery: {alarm_cx}")
        else:
            assert not active.crop(alarm_box).getbbox(), (folder, "Alarm bell must be hidden when alarm is off")
            assert not aod.crop(alarm_box).getbbox(), (folder, "AOD alarm bell must be hidden when alarm is off")
        for mode_name, img in (("active", active), ("aod", aod)):
            assert not img.crop((34, 171, 58, 176)).getbbox(), (folder, mode_name, "Alarm bell encroached on gap above watch battery")
            batt_bbox = img.crop(battery_box).getbbox()
            assert batt_bbox is not None, (folder, mode_name, "missing watch battery")
            batt_w = batt_bbox[2] - batt_bbox[0]
            batt_h = batt_bbox[3] - batt_bbox[1]
            batt_bottom = battery_box[1] + batt_bbox[3] - 1
            assert batt_h > batt_w and batt_w <= 14 and batt_h <= 26, (folder, mode_name, f"Expected compact vertical watch battery, got {batt_w}x{batt_h}")
            assert batt_bottom == 200, (folder, mode_name, f"Expected watch battery bottom aligned with clock baseline (y=200), got {batt_bottom}")
            assert img.crop((43, 177, 49, 180)).getbbox(), (folder, mode_name, "missing watch battery terminal nub")
            assert has_grey_contour(img, (40, 180, 52, 201), min_luma=180), (folder, mode_name, "missing bright watch battery outline")
            if tier == "empty":
                if mode_name == "aod":
                    assert not img.crop((41, 181, 51, 200)).getbbox(), (folder, "0% AOD battery interior must stay pure black")
            elif tier == "low1":
                if mode_name == "aod":
                    assert has_crimson(img, (42, 198, 50, 199)), (folder, "1% AOD battery must show 1 px crimson floor")
                    assert not img.crop((42, 182, 50, 198)).getbbox(), (folder, "empty upper 1% AOD battery cavity must stay pure black")
                else:
                    assert not has_crimson(img, (42, 182, 50, 199)), (folder, "1% active battery keeps existing 0 px rounded fill")
            else:
                fill_box = (42, fill_top, 50, 199)
                if tier == "sea":
                    assert has_sea(img, fill_box), (folder, mode_name, "expected sea-blue watch battery fill")
                elif tier == "amber":
                    assert has_amber(img, fill_box), (folder, mode_name, "expected amber watch battery fill")
                elif tier == "crimson":
                    assert has_crimson(img, fill_box), (folder, mode_name, "expected crimson watch battery fill")
                if mode_name == "aod" and fill_top > 182:
                    assert not img.crop((42, 182, 50, fill_top)).getbbox(), (folder, "empty upper AOD battery cavity must stay pure black")
        for margin in ((41, 181, 42, 200), (50, 181, 51, 200), (41, 181, 51, 182), (41, 199, 51, 200)):
            assert not aod.crop(margin).getbbox(), (folder, f"AOD battery inner margin {margin} leaked non-black pixels")

    for folder in (day, following, cold):
        active = frame(folder)
        steps_shell = active.getpixel((90, 78))
        assert active.getpixel((84, 78)) == (0, 0, 0), f"Expected slanted steps top-left corner, got {active.getpixel((84, 78))}"
        bb_shell = active.getpixel((241, 78))
        bb_nub = active.getpixel((307, 87))
        assert min(steps_shell) >= 180, f"Expected bright visible steps outline, got {steps_shell}"
        assert min(bb_shell) >= 180, f"Expected bright visible Body Battery outline, got {bb_shell}"
        assert min(bb_nub) >= 180, f"Expected bright visible Body Battery terminal, got {bb_nub}"
        aod = frame(folder, "watch-screen-aod.png")
        assert aod.crop((87, 80, 149, 82)).getbbox(), (folder, "missing AOD steps top frame")
        assert aod.crop((241, 80, 306, 82)).getbbox(), (folder, "missing AOD Body Battery top frame")
        assert not active.crop((310, 104, 344, 128)).getbbox(), (folder, "Unexpected icon leaked above notification bubble")
        assert not aod.crop((310, 104, 344, 128)).getbbox(), (folder, "Unexpected AOD icon leaked above notification bubble")
        if folder == cold:
            sat_pace_pt = ring_point(6 * 360.0 / 7.0, 175)
            sat_pace_box = (sat_pace_pt[0] - 6, sat_pace_pt[1] - 6, sat_pace_pt[0] + 6, sat_pace_pt[1] + 6)
            assert active.crop(sat_pace_box).getbbox(), "Expected Saturday pace pointer on ring"
            assert aod.crop(sat_pace_box).getbbox(), "Expected Saturday pace pointer in AOD"


    for name in ("watch-screen.png", "watch-screen-aod.png"):
        day_img = frame(day, name)
        zero_offline = frame(behind, name)
        quad_img = frame(quad, name)
        assert not quad_img.crop((284, 183, 317, 184)).getbbox(), (name, "Notification bubble tail encroached on seconds")

        for img, label in ((day_img, "2-digit"), (quad_img, "2-digit-wide-sec"), (zero_offline, "1-digit")):
            assert not img.crop((56, 150, 102, 208)).getbbox(), (name, label, "Clock encroaches on left alarm/battery gap")
            assert not img.crop((284, 130, 299, 178)).getbbox(), (name, label, "Clock/alarm encroaches on notification bubble gap")
            colon_pts = []
            bright_xs = []
            for y in range(150, 196):
                for x in range(189, 202):
                    r, g, b = img.getpixel((x, y))
                    lum = 0.299 * r + 0.587 * g + 0.114 * b
                    if lum > 15:
                        colon_pts.append((x, lum))
                    if lum > 140:
                        bright_xs.append(x)
            assert colon_pts and bright_xs, (name, label, "Missing centered clock colon")
            lum_cx = sum(x * lum for x, lum in colon_pts) / sum(lum for _, lum in colon_pts)
            bright_mid = (min(bright_xs) + max(bright_xs)) / 2
            assert abs(lum_cx - 194.5) <= 0.6, (name, label, f"Colon visual center {lum_cx:.2f} off screen center 194.5")
            assert abs(bright_mid - 194.0) <= 0.5, (name, label, f"Colon bright face midpoint {bright_mid:.2f} off 194.0")

        assert has_green(day_img, (145, 282, 166, 306)), (name, "Expected green 8 m/s current wind arrow")
        assert has_green(day_img, (166, 282, 184, 306)), (name, "Expected green 8 m/s current wind speed")
        assert has_magenta(zero_offline, (138, 282, 162, 306)), (name, "Expected magenta 17 m/s current wind arrow")
        assert has_magenta(zero_offline, (162, 282, 188, 306)), (name, "Expected magenta 17 m/s current wind speed")
        assert has_grey_contour(quad_img, (145, 282, 184, 306)), (name, "Missing current wind speed must fall back to neutral colour")
        assert not has_green(quad_img, (145, 282, 184, 306)) and not has_magenta(quad_img, (145, 282, 184, 306)), (name, "Missing current wind speed leaked wind scale colour")

        instr_box = (98, 310, 292, 343)
        day_instr = day_img.crop(instr_box).getbbox()
        uv0_instr = zero_offline.crop(instr_box).getbbox()
        assert day_instr is not None and uv0_instr is not None, (name, "Missing lower weather instruments")
        assert has_crimson(day_img, (245, 313, 290, 342)), (name, "Positive UV=10 badge missing")
        assert not zero_offline.crop((265, 313, 290, 342)).getbbox(), (name, "UV=0 badge leaked on right of instrument row")
        assert (day_instr[2] - day_instr[0]) - (uv0_instr[2] - uv0_instr[0]) >= 35, (name, "UV=0 did not collapse badge width")
        uv0_center = instr_box[0] + (uv0_instr[0] + uv0_instr[2]) / 2
        assert abs(uv0_center - 195) <= 4, (name, f"Instrument row off-center when UV=0: {uv0_center}")

        top_bb = day_img.crop(regions["stress"]).getbbox()
        bot_bb = day_img.crop((98, 309, 292, 345)).getbbox()
        assert top_bb is not None and bot_bb is not None
        top_y = regions["stress"][1] + top_bb[1]
        bot_y = 309 + bot_bb[3] - 1
        assert abs((top_y + bot_y) / 2 - 195) <= 3, (name, f"Dial vertical midpoint {(top_y + bot_y) / 2} off-center ({top_y}..{bot_y})")

        thu_img = frame(wide_thu, name)
        thu_pace_pt = ring_point(4 * 360.0 / 7.0, 175)
        thu_pace_box = (thu_pace_pt[0] - 6, thu_pace_pt[1] - 6, thu_pace_pt[0] + 6, thu_pace_pt[1] + 6)
        assert thu_img.crop(thu_pace_box).getbbox(), (name, "Expected Thursday pace pointer on ring")
        assert has_plum(thu_img, (248, 313, 292, 342)), (name, "Expected UV=11 badge in wide Thursday fixture")
        if name == "watch-screen-aod.png":
            assert not thu_img.crop((95, 343, 295, 344)).getbbox(), "Wide Thursday AOD barometer/UV touched pace pointer at y=343"
        else:
            assert not thu_img.crop((95, 343, 114, 344)).getbbox(), "Wide Thursday active barometer encroached above pace pointer"
            assert not thu_img.crop((114, 345, 140, 346)).getbbox(), "Wide Thursday active barometer drop shadow encroached at y=345"
            assert not thu_img.crop((248, 343, 295, 344)).getbbox(), "Wide Thursday active UV=11 badge encroached at y=343"

    low_stress = frame(day).crop(regions["stress"])
    high_stress = frame(following).crop(regions["stress"])
    null_stress = frame(cold).crop(regions["stress"])
    assert ImageChops.difference(low_stress, high_stress).getbbox(), "Low and high stress must differ"
    assert ImageChops.difference(low_stress, null_stress).getbbox(), "Active and missing stress must differ"

    first, second = [frame(folder, "watch-screen-aod.png").convert("L") for folder in (day, following)]
    assert not ImageChops.darker(first, second).getbbox(), "Consecutive minutes share lit pixels"


def light_night(code):
    return (
        quad_goal(code)
        .replace("self.demoHour = 10;", "self.demoHour = 22;")
        .replace("self.demoMinute = 10;", "self.demoMinute = 58;")
        .replace('self.weatherModel.condition = "fog";', 'self.weatherModel.condition = "partly cloudy 60";')
    )


def light_quiet(code):
    return (
        code.replace("self.demoHour = 10;", "self.demoHour = 9;")
        .replace("self.demoMinute = 10;", "self.demoMinute = 11;")
        .replace("self.secondModel.notificationCount = 2;", "self.secondModel.notificationCount = 0;")
        .replace('self.weatherModel.seaTemperature = "8°";', 'self.weatherModel.seaTemperature = null;')
        .replace('self.weatherModel.waveHeight = "0.6";', 'self.weatherModel.waveHeight = null;')
    )


def check_light(work):
    coast, cold, quiet = (Path(work) / state for state in ("coast", "cold-light", "quiet"))
    capture(coast, light_night, light=True)
    capture(cold, cold_start, light=True)
    capture(quiet, light_quiet, light=True)
    for name in ("watch-screen.png", "watch-screen-aod.png"):
        night, offline, morning = [frame(folder, name) for folder in (coast, cold, quiet)]
        for img in (night, offline, morning):
            check_circular_bounds(img)
            for box in ((134, 75, 254, 113), (87, 128, 150, 212), (213, 128, 259, 212), (96, 227, 294, 260)):
                assert img.crop(box).getbbox(), (name, "Missing date, digits or weather", box)
            for gap in ((0, 0, 390, 70), (0, 124, 390, 128), (0, 212, 390, 228), (0, 259, 390, 276), (0, 313, 390, 390)):
                assert not img.crop(gap).getbbox(), (name, "Unexpected full-face elements", gap)
        phone = (96, 82, 126, 108)
        bubble = (257, 75, 317, 125)
        bubble_text = (271, 86, 301, 101)
        assert has_amber(night, phone) and has_amber(offline, phone)
        assert not morning.crop(phone).getbbox() and not morning.crop(bubble).getbbox()
        assert night.crop(bubble_text).getbbox()
        assert offline.crop(bubble).getbbox() and not offline.crop(bubble_text).getbbox()
        sun = (110, 276, 280, 310)
        assert has_gold(night, sun) and has_gold(morning, sun)
        assert not offline.crop(sun).getbbox()
        seconds = (303, 181, 338, 212)
        assert bool(night.crop(seconds).getbbox()) == (name == "watch-screen.png")

    even, odd = [frame(folder, "watch-screen-aod.png").convert("L") for folder in (cold, quiet)]
    assert not ImageChops.darker(even, odd).getbbox(), "Light AOD shared lit pixels across minutes"


if __name__ == "__main__":
    with TemporaryDirectory() as work:
        day, following, behind, triple, quad, cold, low, late, wide_thu = [
            Path(work) / state for state in ("day", "next", "behind", "triple", "quad", "cold", "low", "late", "wide_thu")
        ]
        capture(day, overcast, DEVICE)
        capture(following, next_minute, DEVICE)
        capture(behind, behind_no_workout, DEVICE)
        capture(triple, triple_goal, DEVICE)
        capture(quad, quad_goal, DEVICE)
        capture(cold, cold_start, DEVICE)
        capture(low, low_battery, DEVICE)
        capture(late, late_hour, DEVICE)
        capture(wide_thu, wide_thursday, DEVICE)
        check_forecast(
            frame(day),
            frame(following),
            frame(cold),
            frame(day, "watch-screen-aod.png"),
            frame(following, "watch-screen-aod.png"),
            frame(cold, "watch-screen-aod.png"),
            frame(late),
            frame(late, "watch-screen-aod.png"),
        )
        check_training(frame(day), frame(following), frame(following, "watch-screen-aod.png"), frame(behind), frame(triple), frame(quad), frame(cold))
        check_notifications(day, following, behind, triple, quad, cold)
        check_modes(day, following, behind, triple, quad, cold, wide_thu, low)
        check_light(work)
