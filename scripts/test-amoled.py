"""Verify cold-start rendering and consecutive Always-On minutes on Garmin's simulator."""

from pathlib import Path
from tempfile import TemporaryDirectory

from PIL import Image, ImageChops

from simulator import capture

DEVICE = "instinct3amoled45mm"


def overcast(code):
    return code.replace("var layers = covers[i];", "var layers = [100, 100, 100];")


def cold_start(code):
    return (
        code.replace("self.demoMinute = 10;", "self.demoMinute = 11;")
        .replace("self.weatherModel.sun = new SunModel(55.68, 12.57);", "self.weatherModel = new WeatherModel();")
        .replace("new DailyWeekly(50, 150, 300)", "new DailyWeekly(50, 750, 300)")
    )


def frame(folder, name):
    with Image.open(folder / name) as image:
        return image.convert("RGB")


def check_frames(day, cold):
    clock = (40, 96, 304, 184)
    graph = (45, 231, 345, 291)
    for folder in (day, cold):
        active = frame(folder, "watch-screen.png")
        assert active.crop(clock).getbbox(), folder
        assert bool(active.crop(graph).getbbox()) == (folder == day), folder

    plot = frame(day, "watch-screen.png").crop(graph).convert("L")
    for y in (13, 28, 43):
        assert min(plot.crop((6, y, 294, y + 1)).tobytes()) > 0, "Gap in overcast band"

    before, after = [frame(folder, "watch-screen.png") for folder in (day, cold)]
    minutes = (93, 345, 205, 358)
    assert before.crop(minutes).getbbox()
    assert not ImageChops.difference(before.crop(minutes), after.crop(minutes)).getbbox(), "Goal rollover lost today's share"
    stars = after.crop((93, 332, 205, 343))
    assert stars.crop((0, 0, 11, 11)).getbbox() and stars.crop((12, 0, 23, 11)).getbbox()
    assert not stars.crop((24, 0, 112, 11)).getbbox(), "Unexpected marker after two goals"

    first, second = [frame(folder, "watch-screen-aod.png") for folder in (day, cold)]
    assert not ImageChops.darker(first, second).getbbox(), "Consecutive minutes share lit pixels"


if __name__ == "__main__":
    with TemporaryDirectory() as work:
        day = Path(work) / "day"
        cold = Path(work) / "cold"
        capture(day, overcast, DEVICE)
        capture(cold, cold_start, DEVICE)
        check_frames(day, cold)
