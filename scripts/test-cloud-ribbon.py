import argparse
from pathlib import Path
from tempfile import TemporaryDirectory

from PIL import Image

from simulator import capture

LEFT = 51
HOUR = 12
CENTERS = (220, 235, 250)


def cloud_transitions(code):
    return (
        code.replace("self.weatherModel.sun = new SunModel(55.68, 12.57);", "")
        .replace("var layers = covers[i];", "var cover = i < profile.size() ? profile[i] : 0;")
        .replace(
            "var hours = new Array",
            "var profile = [44, 0, 1, 58, 0, 0, 100, 255, 100, 0, 255, 0, 0, 100, 100, 100, 100, 100, 100, 100, 100, 100, 100, 100];\n"
            "        var hours = new Array",
        )
        .replace(
            "(layers[0] << 16) | (layers[1] << 8) | layers[2]",
            "i < profile.size() ? cover * 0x010101 : null",
        )
        .replace("= rain[i];", "= rain[i] * 0;")
        .replace("= rainAmount[i];", "= rainAmount[i] * 0;")
    )


def cloud_height(image, center, start, end):
    rows = [
        y for y in range(center - 7, center + 8)
        if any(max(image.getpixel((LEFT + x, y))) >= 85 for x in range(start, end))
    ]
    return rows[-1] - rows[0] + 1 if rows else 0


def verify(folder):
    for name in ("watch-screen.png", "watch-screen-aod.png"):
        with Image.open(folder / name) as screen:
            image = screen.convert("RGB")
        dim = name.endswith("-aod.png")
        for center in CENTERS:
            assert not cloud_height(image, center, 56, 64), f"{name}: clear centers connected by cloud at y={center}"
            wet = cloud_height(image, center, 44, 46)
            taper = cloud_height(image, center, 51, 53)
            grow = cloud_height(image, center, 66, 70)
            full = cloud_height(image, center, 74, 76)
            assert 0 < taper < wet, f"{name}: wet-to-clear abrupt at y={center}"
            assert 0 < grow < full, f"{name}: clear-to-wet abrupt at y={center}"
            assert cloud_height(image, center, 82, 84), f"{name}: cloud ended before the missing hour at y={center}"
            assert not cloud_height(image, center, 85, 95), f"{name}: cloud bridged the missing hour at y={center}"
            assert cloud_height(image, center, 96, 98), f"{name}: cloud started after the missing hour at y={center}"
            assert cloud_height(image, center, 286, 288), f"{name}: cloud stopped early at the 24h edge at y={center}"
            missing = image.crop((LEFT + 86, center - 1, LEFT + 94, center + (0 if dim else 1)))
            assert missing.getbbox(), f"{name}: missing data indistinguishable from clear at y={center}"


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--screens", type=Path, help="check an existing active/AOD capture")
    args = parser.parse_args()
    if args.screens:
        verify(args.screens)
    else:
        with TemporaryDirectory() as work:
            folder = Path(work)
            capture(folder, cloud_transitions)
            verify(folder)
