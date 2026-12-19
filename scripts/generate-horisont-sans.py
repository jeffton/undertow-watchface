#!/usr/bin/env python3
"""Rasterize the Horisont status fonts with Pillow and Liberation Sans Bold 2.1.5."""

from argparse import ArgumentParser
from pathlib import Path
from string import ascii_uppercase, digits

from PIL import Image, ImageDraw, ImageFont

NUMERIC = digits + "-.:°×m"
DATE = " " + ascii_uppercase + "ÀÁÂÃÄÅÆÇÈÉÊËÌÍÎÏÐÑÒÓÔÕÖØÙÚÛÜÝÞĄĆČĘĚĞİŁŃŇŐŘŚŠŞŤŰŹŻŽ"
BASELINES = {13: 10, 14: 13, 15: 15, 16: 12, 18: 12, 19: 13}
MONO_ADVANCES = {
    14: {":": 4, "A": 9, "L": 8, "M": 13, "T": 8, "Y": 10, "Z": 8, "Å": 9, "Ä": 9, "Æ": 15},
    15: {":": 4, "m": 12, "A": 9, "T": 10, "V": 9, "W": 13, "Z": 8, "Å": 9, "Ä": 9, "Æ": 16},
    16: {":": 6},
    18: {":": 7, "m": 17},
    19: {":": 7},
}
DESCENDER = 3
ATLAS_WIDTH = 128
OUTPUT = Path(__file__).resolve().parents[1] / "resources/fonts"


def glyph(font, character, baseline):
    advance = MONO_ADVANCES.get(font.size, {}).get(character, round(font.getlength(character)))
    margin = font.size + 1
    bitmap = Image.new("1", (advance + 2 * margin, 2 * margin))
    ImageDraw.Draw(bitmap).text((margin, margin), character, font=font, anchor="ls", fill=1)
    ink = bitmap.getbbox()
    if ink is None:
        return Image.new("1", (1, 1)), 0, 0, advance
    x = max(0, ink[0] - margin)
    y = baseline + ink[1] - margin
    bitmap = bitmap.crop(ink)
    return bitmap, x, y, max(advance, x + bitmap.width)


def render(font_path, size):
    font = ImageFont.truetype(font_path, size, layout_engine=ImageFont.Layout.BASIC)
    name = f"horisont-{size}"
    page = f"{name}.png"
    baseline = BASELINES[size]
    has_date = size in (14, 15)
    line_height = baseline + (DESCENDER if has_date else 0)
    characters = sorted(NUMERIC + (DATE if has_date else ""))
    atlas = Image.new("1", (ATLAS_WIDTH, len(characters) * line_height))
    records = []
    x = y = row_height = strip_width = 0

    for character in characters:
        bitmap, x_offset, y_offset, advance = glyph(font, character, baseline)
        if x + bitmap.width > ATLAS_WIDTH:
            x, y, row_height = 0, y + row_height, 0
        atlas.paste(bitmap, (x, y))
        records.append(
            f"char id={ord(character)} x={x} y={y} width={bitmap.width} height={bitmap.height} "
            f"xoffset={x_offset} yoffset={y_offset} xadvance={advance} page=0 chnl=15"
        )
        x += bitmap.width
        strip_width = max(strip_width, x)
        row_height = max(row_height, bitmap.height)

    atlas = atlas.crop((0, 0, strip_width, y + row_height))
    atlas.save(OUTPUT / page)
    lines = [
        f'info face="Horisont {size}" size={size} bold=1 italic=0 charset="" unicode=1 '
        "stretchH=100 smooth=0 aa=1 padding=0,0,0,0 spacing=0,0 outline=0",
        f"common lineHeight={line_height} base={baseline} scaleW={atlas.width} scaleH={atlas.height} "
        "pages=1 packed=0 alphaChnl=1 redChnl=0 greenChnl=0 blueChnl=0",
        f'page id=0 file="{page}"',
        f"chars count={len(records)}",
        *records,
    ]
    (OUTPUT / f"{name}.fnt").write_text("\n".join(lines) + "\n", encoding="ascii")


def main():
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("font", type=Path, help="path to LiberationSans-Bold.ttf")
    args = parser.parse_args()
    for size in BASELINES:
        render(args.font, size)


if __name__ == "__main__":
    main()
