from datetime import datetime, timezone
from pathlib import Path
import re
import shutil
import subprocess
import tempfile

from PIL import Image


ROOT = Path(__file__).resolve().parents[1]


def render_overcast_day(folder):
    for name in ("manifest.xml", "monkey.jungle"):
        shutil.copy(ROOT / name, folder)
    shutil.copytree(ROOT / "resources", folder / "resources")
    source = folder / "source"
    shutil.copytree(ROOT / "source", source, ignore=shutil.ignore_patterns("WakeServiceSettings.mc"))
    template = source / "background/WakeServiceSettings.mc.template"
    shutil.copy(template, template.with_suffix(""))
    demo = source / "DemoModelsRepository.mc"
    midnight = int(datetime(2026, 10, 25, tzinfo=timezone.utc).timestamp())
    code = re.sub(r"DEMO_DAY_UTC as Number = \d+;", f"DEMO_DAY_UTC as Number = {midnight};", demo.read_text())
    code = re.sub(r"self.demoHour = \d+;", "self.demoHour = 5;", code)
    demo.write_text(code.replace("var layers = covers[i];", "var layers = [100, 100, 100];"))
    scripts = folder / "scripts"
    scripts.mkdir()
    simulator = shutil.copy(ROOT / "scripts/simulate.sh", scripts)
    subprocess.run(["bash", simulator, folder / "out"], check=True)
    with Image.open(folder / "out/watch-screen.png") as screen:
        return screen.crop((112, 118, 161, 148)).convert("L")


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
    with tempfile.TemporaryDirectory() as work:
        check_arc(render_overcast_day(Path(work)))
