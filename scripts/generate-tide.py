"""Generate cel-shaded 3D inked comic clock digits, hollow AOD outline font, and sleep mask."""

from argparse import ArgumentParser
from pathlib import Path
from string import digits

import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy.ndimage import binary_dilation, binary_erosion

ROOT = Path(__file__).resolve().parents[1]
FONTS_OUT = ROOT / "resources-amoled/fonts"
DRAWABLES_OUT = ROOT / "resources-amoled/drawables"
DEFAULT_FONT = Path("/usr/share/fonts/Adwaita/AdwaitaSans-Regular.ttf")


def make_disk(radius):
    r = max(1, int(round(radius)))
    yy, xx = np.ogrid[-r : r + 1, -r : r + 1]
    return (xx * xx + yy * yy) <= radius * radius


def shift_mask(mask, dx, dy):
    h, w = mask.shape
    out = np.zeros_like(mask)
    x0_src = max(0, -dx)
    x1_src = min(w, w - dx)
    y0_src = max(0, -dy)
    y1_src = min(h, h - dy)
    if x1_src > x0_src and y1_src > y0_src:
        out[y0_src + dy : y1_src + dy, x0_src + dx : x1_src + dx] = mask[y0_src:y1_src, x0_src:x1_src]
    return out


def render_glyph_mask(font, char, cell_w, cell_h, oversample, scale, pad_x, pad_y):
    canvas_w = cell_w * oversample
    canvas_h = cell_h * oversample
    tmp = Image.new("L", (canvas_h * 2, canvas_h * 2), 0)
    ImageDraw.Draw(tmp).text((canvas_h // 2, canvas_h // 2), char, font=font, fill=255)
    left, top, right, bottom = tmp.getbbox()
    glyph = tmp.crop((left, top, right, bottom))
    gw = max(1, round(glyph.width * scale))
    gh = max(1, round(glyph.height * scale))
    max_gw = (cell_w - pad_x) * oversample
    if gw > max_gw:
        gw = max_gw
    glyph = glyph.resize((gw, gh), Image.Resampling.LANCZOS)
    canvas = Image.new("L", (canvas_w, canvas_h), 0)
    dx = (canvas_w - gw - 4 * oversample) // 2
    dy = (canvas_h - gh - 4 * oversample) // 2
    canvas.paste(glyph, (max(oversample * 2, dx), max(oversample * 2, dy)))
    return np.array(canvas) > 120


def build_cel_digit(mask, oversample, palette):
    h, w = mask.shape
    rgba = np.zeros((h, w, 4), dtype=np.uint8)

    ext_dx = int(round(4.0 * oversample))
    ext_dy = int(round(5.0 * oversample))
    steps = max(ext_dx, ext_dy)

    ext_all = np.zeros_like(mask)
    ext_side = np.zeros_like(mask)
    ext_bottom = np.zeros_like(mask)
    prev = mask.copy()
    for s in range(1, steps + 1):
        sx = int(round(ext_dx * s / steps))
        sy = int(round(ext_dy * s / steps))
        cur = shift_mask(mask, sx, sy)
        ext_all |= cur
        # Approximate facet orientation using normal of trailing edge
        added = cur & ~prev
        right_edge = added & shift_mask(prev, 1, 0) & ~shift_mask(prev, 0, 1)
        ext_side |= right_edge
        ext_bottom |= added & ~right_edge
        prev = cur

    outer_ink = binary_dilation(mask | ext_all, structure=make_disk(2.2 * oversample))
    face_ink = binary_dilation(mask, structure=make_disk(1.8 * oversample))

    # Paint layers back to front
    # 1. Outer ink silhouette
    rgba[outer_ink] = (*palette["ink"], 255)

    # 2. Extrusion facets (underside dark, right wall slightly lighter)
    ext_only = ext_all & ~face_ink
    # Give right-facing extrusion walls a cel highlight, underside darker
    right_lit = ext_only & shift_mask(mask, ext_dx, 0)
    rgba[ext_only] = (*palette["ext_dark"], 255)
    rgba[right_lit] = (*palette["ext_light"], 255)

    # 3. Inner ink border separating front face from extrusion
    rgba[face_ink] = (*palette["ink"], 255)

    # 4. Front face with hard diagonal cel-shading split + crisp top-left specular rim
    yy, xx = np.mgrid[0:h, 0:w]
    ys, xs = np.where(mask)
    cy = 0.5 * (ys.min() + ys.max())
    cx = 0.5 * (xs.min() + xs.max())
    diag = (yy - cy) + 0.42 * (xx - cx)

    face_top = mask & (diag < 0.08 * (ys.max() - ys.min()))
    face_bot = mask & ~face_top
    rgba[face_top] = (*palette["face_light"], 255)
    rgba[face_bot] = (*palette["face_shadow"], 255)

    # Hard cel specular strip along top-left inner rim
    rim_shift = shift_mask(mask, int(round(2.4 * oversample)), int(round(2.4 * oversample)))
    top_rim = mask & ~rim_shift & (diag < 0.02 * (ys.max() - ys.min()))
    rgba[top_rim] = (*palette["specular"], 255)

    # Subtle bottom-right inner shade edge for chunky comic punch
    bot_shift = shift_mask(mask, -int(round(1.6 * oversample)), -int(round(1.6 * oversample)))
    bot_edge = face_bot & ~bot_shift
    rgba[bot_edge] = (*palette["face_deep"], 255)

    img = Image.fromarray(rgba, mode="RGBA")
    return img.resize((w // oversample, h // oversample), Image.Resampling.LANCZOS)


def build_aod_outline(mask, oversample):
    h, w = mask.shape
    outer = binary_dilation(mask, structure=make_disk(1.1 * oversample))
    inner = binary_erosion(mask, structure=make_disk(1.7 * oversample))
    ring = outer & ~inner
    img = Image.fromarray((ring.astype(np.uint8) * 255), mode="L")
    return img.resize((w // oversample, h // oversample), Image.Resampling.LANCZOS)


def make_mask():
    mask = Image.new("RGBA", (391, 30))
    for y in range(mask.height):
        for x in range(y % 2, mask.width, 2):
            mask.putpixel((x, y), (0, 0, 0, 255))
    mask.save(DRAWABLES_OUT / "sleep-mask.png")


def main():
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("font", nargs="?", type=Path, default=DEFAULT_FONT)
    args = parser.parse_args()

    oversample = 4
    cell_w, cell_h = 46, 76
    font = ImageFont.truetype(str(args.font), cell_h * oversample)
    font.set_variation_by_axes([32, 850])

    ref = Image.new("L", (cell_h * oversample * 2, cell_h * oversample * 2), 0)
    ImageDraw.Draw(ref).text((cell_h * oversample // 2, cell_h * oversample // 2), "0", font=font, fill=255)
    _, rtop, _, rbot = ref.getbbox()
    scale = ((cell_h - 12) * oversample) / (rbot - rtop)

    hour_palette = {
        "ink": (8, 10, 14),
        "ext_light": (106, 117, 130),
        "ext_dark": (66, 74, 84),
        "face_light": (250, 247, 238),
        "face_shadow": (222, 227, 234),
        "face_deep": (198, 206, 216),
        "specular": (255, 255, 255),
    }
    min_palette = {
        "ink": (8, 10, 14),
        "ext_light": (82, 92, 104),
        "ext_dark": (48, 55, 64),
        "face_light": (208, 215, 223),
        "face_shadow": (170, 179, 190),
        "face_deep": (144, 154, 166),
        "specular": (240, 245, 250),
    }

    FONTS_OUT.mkdir(parents=True, exist_ok=True)
    DRAWABLES_OUT.mkdir(parents=True, exist_ok=True)

    sleep_atlas = Image.new("L", (5 * cell_w, 2 * cell_h), 0)
    records = []

    for index, char in enumerate(digits):
        mask = render_glyph_mask(font, char, cell_w, cell_h, oversample, scale, pad_x=10, pad_y=12)
        h_img = build_cel_digit(mask, oversample, hour_palette)
        m_img = build_cel_digit(mask, oversample, min_palette)
        h_img.save(DRAWABLES_OUT / f"digit-h-{char}.png", optimize=True)
        m_img.save(DRAWABLES_OUT / f"digit-m-{char}.png", optimize=True)

        aod_glyph = build_aod_outline(mask, oversample)
        x, y = index % 5 * cell_w, index // 5 * cell_h
        sleep_atlas.paste(aod_glyph, (x, y))
        records.append(
            f"char id={ord(char)} x={x} y={y} width={cell_w} height={cell_h} "
            f"xoffset=0 yoffset=0 xadvance={cell_w} page=0 chnl=15"
        )

    sleep_atlas.save(FONTS_OUT / "tide-sleep.png")
    lines = [
        f'info face="tide-sleep" size={cell_h} bold=0 italic=0 charset="" unicode=1 '
        "stretchH=100 smooth=1 aa=1 padding=0,0,0,0 spacing=0,0 outline=0",
        f"common lineHeight={cell_h} base={cell_h} scaleW={sleep_atlas.width} scaleH={sleep_atlas.height} "
        "pages=1 packed=0 alphaChnl=1 redChnl=0 greenChnl=0 blueChnl=0",
        'page id=0 file="tide-sleep.png"',
        f"chars count={len(records)}",
        *records,
    ]
    (FONTS_OUT / "tide-sleep.fnt").write_text("\n".join(lines) + "\n", encoding="ascii")
    make_mask()


if __name__ == "__main__":
    main()
