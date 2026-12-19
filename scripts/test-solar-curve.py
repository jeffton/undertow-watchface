import argparse
from datetime import datetime, timezone
from pathlib import Path
import re
import shutil
import subprocess
import tempfile

from PIL import Image


ROOT = Path(__file__).resolve().parents[1]
PLOT = (3, 103, 51, 133)
APPROVED_DAY = bytes.fromhex("""
    0ff000000000 fff1e0000000 ffffe0000000 fffffe000000 fffffffe001e fffffffffe1e
    ffffffe00000 fffffe000000 ffffe0000000 0ff000000000 000001e00000 00001ffe0000
    0001fffffe00 000fffffffe0 007fffffffff fe1fffffffff ff87ffffffe0 01e1fffffe00
    0078fffe1e00 241e1ffe0000 49073e000000 92419fe00000 2498c7fe0000 49fe63ffe000
    9fff39fffe00 ffff9cfffe00 49ffc67ffe00 92ffe33fe000 249ff99e0000 492ffcc00000
""")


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
        demo.write_text(code.replace("var layers = covers[i];", "var layers = [100, 100, 100];"))
    scripts = folder / "scripts"
    scripts.mkdir()
    simulator = shutil.copy(ROOT / "scripts/simulate.sh", scripts)
    subprocess.run(["bash", simulator, folder / "out"], check=True)
    return read_plot(folder / "out/watch-screen.png")


def check_approved_day(plot):
    expected = Image.frombytes("1", plot.size, APPROVED_DAY).convert("L")
    mismatches = [
        (x + PLOT[0], y + PLOT[1]) for y in range(plot.height) for x in range(plot.width)
        if plot.getpixel((x, y)) != expected.getpixel((x, y))
    ]
    assert not mismatches, mismatches


def check_arc(plot):
    for x in range(7, 40):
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
    parser.add_argument("--day-screen", type=Path, help="check an existing default demo capture only")
    args = parser.parse_args()
    if args.day_screen:
        check_approved_day(read_plot(args.day_screen))
    else:
        with tempfile.TemporaryDirectory() as work:
            check_approved_day(render_day(Path(work) / "day"))
            check_arc(render_day(Path(work) / "overcast", overcast=True))
