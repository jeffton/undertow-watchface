"""Verify cold-start rendering and consecutive Always-On minutes on Garmin's simulator."""

from pathlib import Path
from tempfile import TemporaryDirectory

from PIL import Image, ImageChops

from simulator import capture

DEVICE = "instinct3amoled45mm"


def cold_start(code):
    return code.replace("self.demoMinute = 10;", "self.demoMinute = 11;").replace(
        "self.weatherModel.sun = new SunModel(55.68, 12.57);",
        "self.weatherModel = new WeatherModel();",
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

    first, second = [frame(folder, "watch-screen-aod.png") for folder in (day, cold)]
    assert not ImageChops.darker(first, second).getbbox(), "Consecutive minutes share lit pixels"


if __name__ == "__main__":
    with TemporaryDirectory() as work:
        day = Path(work) / "day"
        cold = Path(work) / "cold"
        capture(day, lambda code: code, DEVICE)
        capture(cold, cold_start, DEVICE)
        check_frames(day, cold)
