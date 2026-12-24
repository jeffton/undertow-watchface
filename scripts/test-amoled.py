"""Check both display modes, goal rollover and cold starts on Garmin's simulator."""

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
    )


def cold_start(code):
    return (
        code.replace("self.weatherModel.sun = new SunModel(55.68, 12.57);", "self.weatherModel = new WeatherModel();")
        .replace("new DailyWeekly(24000, 24000, 10000)", "new DailyWeekly(0, 0, 10000)")
        .replace("new DailyWeekly(50, 150, 300)", "new DailyWeekly(0, 0, 300)")
    )


def frame(folder, name="watch-screen.png"):
    with Image.open(folder / name) as image:
        return image.convert("RGB")


def check_forecast(day, cold):
    graph = (29, 226, 293, 274)
    assert not cold.crop(graph).getbbox(), "Forecast visible with no weather"
    plot = day.crop(graph).convert("L")
    for y in (8, 24, 40):
        assert min(plot.crop((0, y, plot.width, y + 1)).tobytes()) > 0, "Gap in overcast band"


def check_training(before, after, cold):
    steps = (44, 106, 160, 112)
    minutes = (107, 340, 283, 355)
    track = cold.crop(steps)
    assert track.getbbox() and len(track.getcolors()) == 1, "Empty steps track must be a solid colour"
    assert cold.crop(minutes).getcolors() == [(176 * 15, track.getpixel((0, 0)))], "Empty tracks must match"
    assert len(before.crop(minutes).getcolors()) == 3, "Expected previous days, today and the empty track"
    difference = ImageChops.difference(before.crop(minutes), after.crop(minutes))
    assert not difference.getbbox(), "Goal rollover lost today's share"
    stars = after.crop((107, 326, 283, 339))
    assert stars.crop((0, 0, 11, 13)).getbbox() and stars.crop((14, 0, 25, 13)).getbbox()
    assert not stars.crop((26, 0, 176, 13)).getbbox(), "Unexpected marker after two goals"
    recovery = after.crop((107, 363, 283, 364)).convert("L")
    assert len(recovery.tobytes().split(b"\x00" * 4)) == 4, "Expected four recovery days"


def check_modes(day, following, cold):
    regions = {
        "date": (90, 15, 235, 57),
        "time": (15, 127, 235, 216),
        "pulse": (260, 94, 319, 120),
        "notifications": (296, 150, 368, 219),
    }
    for folder in (day, following, cold):
        for name in ("watch-screen.png", "watch-screen-aod.png"):
            image = frame(folder, name)
            for label, box in regions.items():
                assert image.crop(box).getbbox(), (folder, name, label)

    first, second = [frame(folder, "watch-screen-aod.png").convert("L") for folder in (day, following)]
    assert not ImageChops.darker(first, second).getbbox(), "Consecutive minutes share lit pixels"


if __name__ == "__main__":
    with TemporaryDirectory() as work:
        day, following, cold = [Path(work) / state for state in ("day", "next", "cold")]
        capture(day, overcast, DEVICE)
        capture(following, next_minute, DEVICE)
        capture(cold, cold_start, DEVICE)
        check_forecast(frame(day), frame(cold))
        check_training(frame(day), frame(following), frame(cold))
        check_modes(day, following, cold)
