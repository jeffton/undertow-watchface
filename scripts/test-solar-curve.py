import argparse
from datetime import datetime, timezone
from pathlib import Path
import re
import tempfile

from PIL import Image

from simulator import capture

PLOT = (51, 215, 339, 265)


def read_plot(path):
    with Image.open(path) as screen:
        return screen.crop(PLOT).convert("RGB")


def overcast_day(code):
    midnight = int(datetime(2026, 10, 25, tzinfo=timezone.utc).timestamp())
    code = re.sub(r"DEMO_DAY_UTC as Number = \d+;", f"DEMO_DAY_UTC as Number = {midnight};", code)
    code = re.sub(r"self.demoHour = \d+;", "self.demoHour = 5;", code)
    zeros = ",".join(["0"] * 48)
    code = re.sub(r"var rain = \[.*?\];", f"var rain = [{zeros}];", code, flags=re.DOTALL)
    return code.replace("var layers = covers[i];", "var layers = [100, 100, 100];")


def is_sun_gold(rgb):
    r, g, b = rgb
    return r >= 180 and g >= 115 and b <= 95


def check_arc(plot):
    ys_by_x = {}
    for x in range(plot.width):
        ys = [y for y in range(plot.height) if is_sun_gold(plot.getpixel((x, y)))]
        if ys:
            ys_by_x[x] = (min(ys), max(ys))

    lit_xs = sorted(ys_by_x)
    assert 95 <= len(lit_xs) <= 145, f"Unexpected 24h solar arc width on Oct 25: {len(lit_xs)} columns"
    for a, b in zip(lit_xs, lit_xs[1:]):
        assert b - a <= 2, f"Break in overcast solar arc between x={a} and x={b}"

    mid_xs = lit_xs[12:-12]
    for x in mid_xs:
        top, bot = ys_by_x[x]
        assert bot - top >= 1, f"Solar stroke too thin at x={x}: {top}..{bot}"
        above = [sum(plot.getpixel((x, y))) for y in range(max(0, top - 2), top)]
        below = [sum(plot.getpixel((x, y))) for y in range(bot + 1, min(plot.height, bot + 3))]
        assert min(above + below) <= 95, f"Missing ink outline around solar arc at x={x}"

    peak_y = min(ys_by_x[x][0] for x in lit_xs)
    assert peak_y < 32, f"Expected solar arc peak well above horizon, got y={peak_y}"
    assert ys_by_x[lit_xs[0]][1] >= 44, f"Sunrise did not meet horizon cleanly: {ys_by_x[lit_xs[0]]}"
    assert ys_by_x[lit_xs[-1]][1] >= 44, f"Sunset did not meet horizon cleanly: {ys_by_x[lit_xs[-1]]}"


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
