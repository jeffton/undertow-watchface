"""Generate cel-shaded 3D Space Grotesk active & slim AOD clock digits, custom UI bmfonts, and sleep mask."""

from argparse import ArgumentParser
from pathlib import Path
from string import digits

import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy.ndimage import binary_dilation

ROOT = Path(__file__).resolve().parents[1]
FONTS_OUT = ROOT / "resources/fonts"
DRAWABLES_OUT = ROOT / "resources/drawables"

MED_CHARS = " 0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZÆØÅÄÖÜÉ-.:/°"
SMALL_CHARS = " 0123456789-.:°m×"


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


def load_font(path, size, weight):
    font = ImageFont.truetype(str(path), size)
    try:
        font.set_variation_by_axes([weight])
    except Exception:
        pass
    return font


def render_glyph_mask(font, char, cell_w, cell_h, oversample, scale, pad_x):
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
    for s in range(1, steps + 1):
        sx = int(round(ext_dx * s / steps))
        sy = int(round(ext_dy * s / steps))
        ext_all |= shift_mask(mask, sx, sy)

    outer_ink = binary_dilation(mask | ext_all, structure=make_disk(2.2 * oversample))
    face_ink = binary_dilation(mask, structure=make_disk(1.8 * oversample))

    rgba[outer_ink] = (*palette["ink"], 255)

    ext_only = ext_all & ~face_ink
    right_lit = ext_only & shift_mask(mask, ext_dx, 0)
    rgba[ext_only] = (*palette["ext_dark"], 255)
    rgba[right_lit] = (*palette["ext_light"], 255)

    rgba[face_ink] = (*palette["ink"], 255)

    yy, xx = np.mgrid[0:h, 0:w]
    ys, xs = np.where(mask)
    cy = 0.5 * (ys.min() + ys.max())
    cx = 0.5 * (xs.min() + xs.max())
    diag = (yy - cy) + 0.42 * (xx - cx)

    face_top = mask & (diag < 0.08 * (ys.max() - ys.min()))
    face_bot = mask & ~face_top
    rgba[face_top] = (*palette["face_light"], 255)
    rgba[face_bot] = (*palette["face_shadow"], 255)

    rim_shift = shift_mask(mask, int(round(2.4 * oversample)), int(round(2.4 * oversample)))
    top_rim = mask & ~rim_shift & (diag < 0.02 * (ys.max() - ys.min()))
    rgba[top_rim] = (*palette["specular"], 255)

    bot_shift = shift_mask(mask, -int(round(1.6 * oversample)), -int(round(1.6 * oversample)))
    bot_edge = face_bot & ~bot_shift
    rgba[bot_edge] = (*palette["face_deep"], 255)

    img = Image.fromarray(rgba, mode="RGBA")
    return img.resize((w // oversample, h // oversample), Image.Resampling.LANCZOS)


def render_slim_mask(font, char, cell_w, cell_h, oversample, scale, x_scale):
    canvas_w = cell_w * oversample
    canvas_h = cell_h * oversample
    tmp = Image.new("L", (canvas_h * 2, canvas_h * 2), 0)
    ImageDraw.Draw(tmp).text((canvas_h // 2, canvas_h // 2), char, font=font, fill=255)
    left, top, right, bottom = tmp.getbbox()
    glyph = tmp.crop((left, top, right, bottom))
    gw = max(1, round(glyph.width * scale * x_scale))
    gh = max(1, round(glyph.height * scale))
    max_gw = (cell_w - 10) * oversample
    if gw > max_gw:
        gw = max_gw
    glyph = glyph.resize((gw, gh), Image.Resampling.LANCZOS)
    canvas = Image.new("L", (canvas_w, canvas_h), 0)
    dx = (canvas_w - gw - 4 * oversample) // 2
    dy = (canvas_h - gh - 4 * oversample) // 2
    canvas.paste(glyph, (max(oversample * 2, dx), max(oversample * 2, dy)))
    return np.array(canvas) > 120


def build_aod_cel_digit(mask, oversample, palette):
    h, w = mask.shape
    rgba = np.zeros((h, w, 4), dtype=np.uint8)

    ext_dx = int(round(3.5 * oversample))
    ext_dy = int(round(4.2 * oversample))
    steps = max(ext_dx, ext_dy)

    ext_all = np.zeros_like(mask)
    for s in range(1, steps + 1):
        sx = int(round(ext_dx * s / steps))
        sy = int(round(ext_dy * s / steps))
        ext_all |= shift_mask(mask, sx, sy)

    face_ink = binary_dilation(mask, structure=make_disk(1.5 * oversample))
    ext_only = ext_all & ~face_ink
    right_lit = ext_only & shift_mask(mask, ext_dx, 0)
    rgba[ext_only] = (*palette["ext_dark"], 255)
    rgba[right_lit] = (*palette["ext_light"], 255)

    yy, xx = np.mgrid[0:h, 0:w]
    ys, xs = np.where(mask)
    cy = 0.5 * (ys.min() + ys.max())
    cx = 0.5 * (xs.min() + xs.max())
    diag = (yy - cy) + 0.42 * (xx - cx)

    face_top = mask & (diag < 0.08 * (ys.max() - ys.min()))
    face_bot = mask & ~face_top
    rgba[face_top] = (*palette["face_light"], 255)
    rgba[face_bot] = (*palette["face_shadow"], 255)

    rim_shift = shift_mask(mask, int(round(2.0 * oversample)), int(round(2.0 * oversample)))
    top_rim = mask & ~rim_shift & (diag < 0.02 * (ys.max() - ys.min()))
    rgba[top_rim] = (*palette["specular"], 255)

    bot_shift = shift_mask(mask, -int(round(1.4 * oversample)), -int(round(1.4 * oversample)))
    bot_edge = face_bot & ~bot_shift
    rgba[bot_edge] = (*palette["face_deep"], 255)

    img = Image.fromarray(rgba, mode="RGBA")
    out = img.resize((w // oversample, h // oversample), Image.Resampling.LANCZOS)
    arr = np.array(out)
    arr[arr[..., 3] <= 24] = 0
    return Image.fromarray(arr, mode="RGBA")


def build_bmfont(path, name, px_size, weight, chars, extra_tracking=0):
    oversample = 4
    font = load_font(path, px_size * oversample, weight)
    ascent, descent = font.getmetrics()
    # Measure cap-height ('H') and diacritic top ('Å') so caps sit optically centered in lineHeight
    probe = Image.new("L", (px_size * oversample * 3, px_size * oversample * 3), 0)
    origin_y = px_size * oversample
    ImageDraw.Draw(probe).text((px_size * oversample, origin_y), "H", font=font, fill=255)
    _, h_top, _, h_bot = probe.getbbox()

    probe_a = Image.new("L", (px_size * oversample * 3, px_size * oversample * 3), 0)
    ImageDraw.Draw(probe_a).text((px_size * oversample, origin_y), "Å", font=font, fill=255)
    _, a_top, _, _ = probe_a.getbbox()

    cap_h = h_bot - h_top
    diacritic_above = max(0, h_top - a_top)
    # Keep symmetrical top/bottom padding around cap height so VCENTER aligns capitals & digits dead-center
    pad_top = max(diacritic_above + oversample, int(round(cap_h * 0.24)))
    pad_bot = pad_top
    total_h_os = cap_h + pad_top + pad_bot
    line_h = int(round(total_h_os / oversample))
    draw_y = pad_top - (h_top - origin_y)
    base_px = int(round((pad_top + cap_h) / oversample))

    rendered = []
    for ch in chars:
        adv_os = font.getlength(ch)
        adv_px = max(1, int(round(adv_os / oversample))) + extra_tracking
        if ch == " ":
            rendered.append((ch, None, 0, 0, adv_px))
            continue
        cw_os = max(int(round(adv_os)) + px_size * oversample * 2, px_size * oversample * 3)
        ox = px_size * oversample
        tmp = Image.new("L", (cw_os, total_h_os + px_size * oversample), 0)
        ImageDraw.Draw(tmp).text((ox, draw_y), ch, font=font, fill=255)
        bbox = tmp.getbbox()
        if bbox is None:
            rendered.append((ch, None, 0, 0, adv_px))
            continue
        l, t, r, b = bbox
        # Snap crop box to oversample grid with 1px safety border
        gl = max(0, (l // oversample) * oversample)
        gt = max(0, (t // oversample) * oversample)
        gr = min(tmp.width, ((r + oversample - 1) // oversample) * oversample)
        gb = min(tmp.height, ((b + oversample - 1) // oversample) * oversample)
        crop = tmp.crop((gl, gt, gr, gb))
        gw = max(1, crop.width // oversample)
        gh = max(1, crop.height // oversample)
        glyph = crop.resize((gw, gh), Image.Resampling.LANCZOS)
        xoff = (gl - ox) // oversample
        yoff = gt // oversample
        rendered.append((ch, glyph, xoff, yoff, adv_px))

    # Pack into compact atlas rows (max width 256)
    max_atlas_w = 256
    pad = 1
    cx, cy, row_h = pad, pad, 0
    placements = []
    atlas_w = 0
    for ch, glyph, xoff, yoff, adv_px in rendered:
        if glyph is None:
            placements.append((ch, None, 0, 0, 0, 0, xoff, yoff, adv_px))
            continue
        gw, gh = glyph.size
        if cx + gw + pad > max_atlas_w:
            cx = pad
            cy += row_h + pad
            row_h = 0
        placements.append((ch, glyph, cx, cy, gw, gh, xoff, yoff, adv_px))
        cx += gw + pad
        atlas_w = max(atlas_w, cx)
        row_h = max(row_h, gh)

    atlas_h = cy + row_h + pad
    atlas = Image.new("L", (max(1, atlas_w), max(1, atlas_h)), 0)
    records = []
    for ch, glyph, x, y, gw, gh, xoff, yoff, adv_px in placements:
        if glyph is not None:
            atlas.paste(glyph, (x, y))
        records.append(
            f"char id={ord(ch)} x={x} y={y} width={gw} height={gh} "
            f"xoffset={xoff} yoffset={yoff} xadvance={adv_px} page=0 chnl=15"
        )

    atlas.save(FONTS_OUT / f"{name}.png", optimize=True)
    lines = [
        f'info face="{name}" size={line_h} bold=1 italic=0 charset="" unicode=1 '
        "stretchH=100 smooth=1 aa=1 padding=0,0,0,0 spacing=1,1 outline=0",
        f"common lineHeight={line_h} base={base_px} scaleW={atlas.width} scaleH={atlas.height} "
        "pages=1 packed=0 alphaChnl=1 redChnl=0 greenChnl=0 blueChnl=0",
        f'page id=0 file="{name}.png"',
        f"chars count={len(records)}",
        *records,
    ]
    (FONTS_OUT / f"{name}.fnt").write_text("\n".join(lines) + "\n", encoding="ascii")
    print(f"Built {name}: lineHeight={line_h}, atlas={atlas.width}x{atlas.height}, chars={len(records)}")


def make_mask():
    mask = Image.new("RGBA", (391, 30))
    for y in range(mask.height):
        for x in range(y % 2, mask.width, 2):
            mask.putpixel((x, y), (0, 0, 0, 255))
    mask.save(DRAWABLES_OUT / "sleep-mask.png")


def main():
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("font", type=Path, help="Path to SpaceGrotesk.ttf")
    args = parser.parse_args()

    oversample = 4
    cell_w, cell_h = 44, 72
    font = load_font(args.font, cell_h * oversample, 700)
    aod_font = load_font(args.font, cell_h * oversample, 500)

    ref = Image.new("L", (cell_h * oversample * 2, cell_h * oversample * 2), 0)
    ImageDraw.Draw(ref).text((cell_h * oversample // 2, cell_h * oversample // 2), "0", font=font, fill=255)
    _, rtop, _, rbot = ref.getbbox()
    scale = ((cell_h - 12) * oversample) / (rbot - rtop)

    aod_ref = Image.new("L", (cell_h * oversample * 2, cell_h * oversample * 2), 0)
    ImageDraw.Draw(aod_ref).text((cell_h * oversample // 2, cell_h * oversample // 2), "0", font=aod_font, fill=255)
    _, atop, _, abot = aod_ref.getbbox()
    aod_scale = ((cell_h - 12) * oversample) / (abot - atop)

    hour_palette = {
        "ink": (8, 10, 14),
        "ext_light": (108, 119, 132),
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

    aod_hour_palette = {
        "ext_light": (130, 142, 156),
        "ext_dark": (82, 92, 104),
        "face_light": (250, 247, 238),
        "face_shadow": (214, 220, 228),
        "face_deep": (184, 193, 204),
        "specular": (255, 255, 255),
    }
    aod_min_palette = {
        "ext_light": (96, 108, 122),
        "ext_dark": (62, 70, 82),
        "face_light": (208, 215, 223),
        "face_shadow": (166, 175, 186),
        "face_deep": (136, 146, 158),
        "specular": (240, 245, 250),
    }

    FONTS_OUT.mkdir(parents=True, exist_ok=True)
    DRAWABLES_OUT.mkdir(parents=True, exist_ok=True)

    light_w, light_h = 52, 84
    light_scale = 68 / (cell_h - 12)
    light = Image.new("RGBA", (10 * light_w, 2 * light_h))
    light_aod = Image.new("RGBA", light.size)
    for char in digits:
        mask = render_glyph_mask(font, char, cell_w, cell_h, oversample, scale, pad_x=10)
        h_img = build_cel_digit(mask, oversample, hour_palette)
        m_img = build_cel_digit(mask, oversample, min_palette)
        h_img.save(DRAWABLES_OUT / f"digit-h-{char}.png", optimize=True)
        m_img.save(DRAWABLES_OUT / f"digit-m-{char}.png", optimize=True)

        aod_mask = render_slim_mask(aod_font, char, cell_w, cell_h, oversample, aod_scale, 0.75)
        ah_img = build_aod_cel_digit(aod_mask, oversample, aod_hour_palette)
        am_img = build_aod_cel_digit(aod_mask, oversample, aod_min_palette)
        ah_img.save(DRAWABLES_OUT / f"digit-aod-h-{char}.png", optimize=True)
        am_img.save(DRAWABLES_OUT / f"digit-aod-m-{char}.png", optimize=True)

        x = int(char) * light_w
        light_mask = render_glyph_mask(font, char, light_w, light_h, oversample, scale * light_scale, pad_x=12)
        light.paste(build_cel_digit(light_mask, oversample, hour_palette), (x, 0))
        light.paste(build_cel_digit(light_mask, oversample, min_palette), (x, light_h))
        slim = render_slim_mask(aod_font, char, light_w, light_h, oversample, aod_scale * light_scale, 0.72)
        light_aod.paste(build_aod_cel_digit(slim, oversample, aod_hour_palette), (x, 0))
        light_aod.paste(build_aod_cel_digit(slim, oversample, aod_min_palette), (x, light_h))

    light.save(DRAWABLES_OUT / "light-digits.png", optimize=True)
    light_aod.save(DRAWABLES_OUT / "light-digits-aod.png", optimize=True)
    build_bmfont(args.font, "comic-title", 28, 700, MED_CHARS, extra_tracking=1)
    build_bmfont(args.font, "comic-large", 26, 700, MED_CHARS, extra_tracking=0)
    build_bmfont(args.font, "comic-med", 23, 700, SMALL_CHARS, extra_tracking=0)
    build_bmfont(args.font, "comic-small", 18, 700, SMALL_CHARS, extra_tracking=0)
    make_mask()


if __name__ == "__main__":
    main()
