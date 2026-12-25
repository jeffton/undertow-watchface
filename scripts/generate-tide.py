"""Generate smooth anti-aliased Inter/Adwaita clock fonts and Always-On checkerboard mask."""

from argparse import ArgumentParser
from pathlib import Path
from string import digits

from PIL import Image, ImageDraw, ImageFont

OUTPUT = Path(__file__).resolve().parents[1] / "resources-amoled/fonts"
DEFAULT_FONT = Path("/usr/share/fonts/Adwaita/AdwaitaSans-Regular.ttf")


def render(path, name, weight, cell_width, height):
    oversample = 6
    font = ImageFont.truetype(str(path), height * oversample)
    font.set_variation_by_axes([32, weight])

    ref = Image.new("L", (height * oversample * 2, height * oversample * 2))
    ImageDraw.Draw(ref).text((height * oversample // 2, height * oversample // 2), "0", font=font, fill=255)
    _, rtop, _, rbot = ref.getbbox()
    ref_h = rbot - rtop
    scale = (height - 2) / ref_h

    atlas = Image.new("L", (5 * cell_width, 2 * height))
    records = []

    for index, char in enumerate(digits):
        canvas = Image.new("L", (height * oversample * 2, height * oversample * 2))
        ImageDraw.Draw(canvas).text((height * oversample // 2, height * oversample // 2), char, font=font, fill=255)
        left, top, right, bottom = canvas.getbbox()
        glyph = canvas.crop((left, top, right, bottom))
        gw = max(1, round(glyph.width * scale))
        gh = max(1, round(glyph.height * scale))
        if gw > cell_width - 4:
            gw = cell_width - 4
        glyph = glyph.resize((gw, gh), Image.Resampling.LANCZOS)
        x, y = index % 5 * cell_width, index // 5 * height
        dx = (cell_width - gw) // 2
        dy = (height - gh) // 2
        atlas.paste(glyph, (x + dx, y + dy))
        records.append(
            f"char id={ord(char)} x={x} y={y} width={cell_width} height={height} "
            f"xoffset=0 yoffset=0 xadvance={cell_width} page=0 chnl=15"
        )

    atlas.save(OUTPUT / f"{name}.png")
    lines = [
        f'info face="{name}" size={height} bold=0 italic=0 charset="" unicode=1 '
        "stretchH=100 smooth=1 aa=1 padding=0,0,0,0 spacing=0,0 outline=0",
        f"common lineHeight={height} base={height} scaleW={atlas.width} scaleH={atlas.height} "
        "pages=1 packed=0 alphaChnl=1 redChnl=0 greenChnl=0 blueChnl=0",
        f'page id=0 file="{name}.png"',
        f"chars count={len(records)}",
        *records,
    ]
    (OUTPUT / f"{name}.fnt").write_text("\n".join(lines) + "\n", encoding="ascii")


def make_mask():
    mask = Image.new("RGBA", (391, 30))
    for y in range(mask.height):
        for x in range(y % 2, mask.width, 2):
            mask.putpixel((x, y), (0, 0, 0, 255))
    mask.save(OUTPUT.parent / "drawables" / "sleep-mask.png")


if __name__ == "__main__":
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("font", nargs="?", type=Path, default=DEFAULT_FONT)
    args = parser.parse_args()
    render(args.font, "tide-clock", 700, 45, 76)
    render(args.font, "tide-sleep", 240, 45, 76)
    make_mask()
