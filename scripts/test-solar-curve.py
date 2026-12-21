import argparse
from datetime import datetime, timezone
from pathlib import Path
import re
import tempfile

from PIL import Image

from simulator import capture

PLOT = (3, 103, 131, 127)


def read_plot(path):
    with Image.open(path) as screen:
        return screen.crop(PLOT).convert("L")


def overcast_day(code):
    midnight = int(datetime(2026, 10, 25, tzinfo=timezone.utc).timestamp())
    code = re.sub(r"DEMO_DAY_UTC as Number = \d+;", f"DEMO_DAY_UTC as Number = {midnight};", code)
    code = re.sub(r"self.demoHour = \d+;", "self.demoHour = 5;", code)
    code = re.sub(r"var rain = \[.*?\];", "var rain = [0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0];", code)
    return code.replace("var layers = covers[i];", "var layers = [100, 100, 100];")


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
            capture(Path(work), overcast_day)
            check_arc(read_plot(Path(work) / "watch-screen.png"))
