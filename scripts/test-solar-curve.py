import argparse
from datetime import datetime, timezone
from pathlib import Path
import re
import shutil
import subprocess
import tempfile

from PIL import Image


ROOT = Path(__file__).resolve().parents[1]
PLOT = (3, 105, 137, 132)


def read_plot(path):
    with Image.open(path) as screen:
        return screen.crop(PLOT).convert("L")


def render_day(folder, overcast=False):
    folder.mkdir()
    for name in ("manifest.xml", "monkey.jungle"):
        shutil.copy(ROOT / name, folder)
    shutil.copytree(ROOT / "resources", folder / "resources")
    source = folder / "source"
    shutil.copytree(ROOT / "source", source, ignore=shutil.ignore_patterns("WakeServiceSettings.mc"))
    template = source / "background/WakeServiceSettings.mc.template"
    shutil.copy(template, template.with_suffix(""))
    if overcast:
        demo = source / "DemoModelsRepository.mc"
        midnight = int(datetime(2026, 10, 25, tzinfo=timezone.utc).timestamp())
        code = re.sub(r"DEMO_DAY_UTC as Number = \d+;", f"DEMO_DAY_UTC as Number = {midnight};", demo.read_text())
        code = re.sub(r"self.demoHour = \d+;", "self.demoHour = 5;", code)
        code = re.sub(r"var rain = \[.*?\];", "var rain = [0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0];", code)
        demo.write_text(code.replace("var layers = covers[i];", "var layers = [100, 100, 100];"))
    scripts = folder / "scripts"
    scripts.mkdir()
    simulator = shutil.copy(ROOT / "scripts/simulate.sh", scripts)
    subprocess.run(["bash", simulator, folder / "out"], check=True)
    return read_plot(folder / "out/watch-screen.png")


def check_arc(plot):
    for x in range(25, 105):
        ink = [y for y in range(plot.height) if plot.getpixel((x, y)) == 0]
        assert [y - ink[0] for y in ink] == [0, 1, 4, 5], (x, ink)

    previous = None
    for y in range(plot.height - 3, plot.height):
        row = plot.crop((0, y, plot.width, y + 1)).tobytes()
        runs = list(re.finditer(rb"\x00+", row))
        assert len(runs) == 4, (y, runs)
        edges = [runs[0].start(), runs[1].start(), runs[2].end(), runs[3].end()]
        if previous is not None:
            for i, direction in enumerate((-1, -1, 1, 1)):
                assert (edges[i] - previous[i]) * direction > 0, (y, previous, edges)
        previous = edges


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--overcast-screen", type=Path, help="check an existing overcast capture only")
    args = parser.parse_args()
    if args.overcast_screen:
        check_arc(read_plot(args.overcast_screen))
    else:
        with tempfile.TemporaryDirectory() as work:
            check_arc(render_day(Path(work) / "overcast", overcast=True))
