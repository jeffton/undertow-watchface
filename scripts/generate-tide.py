"""Make tabular clock digits and a complementary Always-On pixel mask."""

from argparse import ArgumentParser
from pathlib import Path
from string import digits

from PIL import Image, ImageDraw, ImageFont

OUTPUT = Path(__file__).resolve().parents[1] / "resources-amoled/fonts"


def render(path, name, width, height):
    font = ImageFont.truetype(path, height * 6)
    atlas = Image.new("L", (5 * width, 2 * height))
    records = []
    left, _, right, _ = font.getmask("0").getbbox()
    zero_width = right - left
    for index, char in enumerate(digits):
        glyph = Image.new("L", (font.size, font.size * 2))
        ImageDraw.Draw(glyph).text((0, 0), char, font=font, fill=255)
        glyph = glyph.crop(glyph.getbbox())
        ink_width = round((width - 6) * glyph.width / zero_width)
        glyph = glyph.resize((ink_width, height), Image.Resampling.LANCZOS)
        x, y = index % 5 * width, index // 5 * height
        atlas.paste(glyph, (x + (width - ink_width) // 2, y))
        records.append(
            f"char id={ord(char)} x={x} y={y} width={width} height={height} "
            f"xoffset=0 yoffset=0 xadvance={width} page=0 chnl=15"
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
    parser.add_argument("folder", type=Path, help="directory with the SairaSemiCondensed TTFs")
    args = parser.parse_args()
    render(args.folder / "SairaSemiCondensed-ExtraBold.ttf", "tide-clock", 49, 86)
    render(args.folder / "SairaSemiCondensed-Light.ttf", "tide-sleep", 49, 86)
    make_mask()
