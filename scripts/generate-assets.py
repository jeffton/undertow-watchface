"""Generate sharp ligne-claire cel-shaded 3D comic RGBA PNG icons for Instinct 3 AMOLED."""

from pathlib import Path
import subprocess
import tempfile

from PIL import Image

OUT = Path(__file__).resolve().parents[1] / "resources/drawables"
INK = "#080A0E"


def render_svg(svg, width, height, filename):
    OUT.mkdir(parents=True, exist_ok=True)
    oversample = 3
    with tempfile.TemporaryDirectory() as work:
        src = Path(work) / "icon.svg"
        big = Path(work) / "icon-3x.png"
        src.write_text(svg, encoding="utf-8")
        subprocess.run(
            ["rsvg-convert", "-w", str(width * oversample), "-h", str(height * oversample), "-o", str(big), str(src)],
            check=True,
        )
        with Image.open(big) as img:
            final = img.convert("RGBA").resize((width, height), Image.Resampling.LANCZOS)
            final.save(OUT / filename, optimize=True)


HEART_PATH = (
    "M32 26.5 "
    "C32 26.5 21.0 19.6 19.4 12.6 "
    "C18.3 8.0 21.7 4.2 26.0 4.2 "
    "C28.8 4.2 30.9 5.8 32.0 8.0 "
    "C33.1 5.8 35.2 4.2 38.0 4.2 "
    "C42.3 4.2 45.7 8.0 44.6 12.6 "
    "C43.0 19.6 32 26.5 32 26.5 Z"
)

BOLT_LEFT = "M10.5 5.0 L4.3 7.3 L10.6 13.1 L6.7 14.5 L18.1 24.8 L11.5 16.1 L15.5 14.7 Z"
BOLT_RIGHT = "M53.5 5.0 L59.7 7.3 L53.4 13.1 L57.3 14.5 L45.9 24.8 L52.5 16.1 L48.5 14.7 Z"


def sparks_svg(fill, hi):
    return f"""
  <g stroke="{INK}" stroke-width="1.3" stroke-linejoin="round">
    <path d="M16.8 4.0 L18.6 6.0 L16.2 7.8 L14.4 5.8 Z" fill="{hi}"/>
    <path d="M4.8 14.8 L6.6 17.0 L4.2 18.4 L2.4 16.2 Z" fill="{hi}"/>
    <path d="M9.4 22.8 L11.2 24.8 L8.8 26.4 L7.0 24.4 Z" fill="{fill}"/>
    <path d="M47.2 4.0 L45.4 6.0 L47.8 7.8 L49.6 5.8 Z" fill="{hi}"/>
    <path d="M59.2 14.8 L57.4 17.0 L59.8 18.4 L61.6 16.2 Z" fill="{hi}"/>
    <path d="M54.6 22.8 L52.8 24.8 L55.2 26.4 L57.0 24.4 Z" fill="{fill}"/>
  </g>
"""


def bolts_svg(fill):
    return f"""
  <g stroke="{INK}" stroke-width="3.0" stroke-linejoin="round" stroke-linecap="round" fill="none">
    <path d="{BOLT_LEFT}"/>
    <path d="{BOLT_RIGHT}"/>
  </g>
  <g stroke="none">
    <path d="{BOLT_LEFT}" fill="{fill}"/>
    <path d="{BOLT_RIGHT}" fill="{fill}"/>
  </g>
"""


def cel_heart_svg(base_col, shadow_col, rim_col, extra_back="", extra_front=""):
    return f"""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 30">
  <defs>
    <clipPath id="hc"><path d="{HEART_PATH}"/></clipPath>
  </defs>
  {extra_back}
  <g transform="translate(1.8 2.0)">
    <path d="{HEART_PATH}" fill="#1E2329" stroke="{INK}" stroke-width="1.8" stroke-linejoin="round"/>
  </g>
  <path d="{HEART_PATH}" fill="{base_col}"/>
  <g clip-path="url(#hc)">
    <path d="M46 6 C43 17 34 22 21 24 L47 29 Z" fill="{shadow_col}"/>
    <path d="M21 12 C21 7.5 24 5.8 27.5 6.0" fill="none" stroke="{rim_col}" stroke-width="2.1" stroke-linecap="round"/>
    <ellipse cx="25.8" cy="9.4" rx="2.7" ry="1.5" transform="rotate(-24 25.8 9.4)" fill="#FFFFFF" opacity="0.82"/>
  </g>
  <path d="{HEART_PATH}" fill="none" stroke="{INK}" stroke-width="2.0" stroke-linejoin="round"/>
  {extra_front}
</svg>"""


def stress_svg(kind):
    if kind == "null":
        return cel_heart_svg("#8A939E", "#5A626B", "#B7BFC9")

    if kind == "rest":
        in_l = "M16.2 4.6 C14.4 7.4 14.0 10.5 14.7 13.7 C16.0 18.9 19.5 22.6 23.5 26.1"
        in_r = "M47.8 4.6 C49.6 7.4 50.0 10.5 49.3 13.7 C48.0 18.9 44.5 22.6 40.5 26.1"
        out_l = "M10.3 6.9 C9.6 9.7 9.6 12.0 10.3 14.8 C11.0 18.1 12.5 20.8 14.6 23.5"
        out_r = "M53.7 6.9 C54.4 9.7 54.4 12.0 53.7 14.8 C53.0 18.1 51.5 20.8 49.4 23.5"
        ripples = f"""
  <g fill="none" stroke-linecap="round" stroke-linejoin="round">
    <path d="{in_l}" stroke="{INK}" stroke-width="4.2"/>
    <path d="{in_l}" stroke="#6AC7E0" stroke-width="2.2"/>
    <path d="{in_r}" stroke="{INK}" stroke-width="4.2"/>
    <path d="{in_r}" stroke="#6AC7E0" stroke-width="2.2"/>
    <path d="{out_l}" stroke="{INK}" stroke-width="3.6"/>
    <path d="{out_l}" stroke="#3D85A1" stroke-width="1.8"/>
    <path d="{out_r}" stroke="{INK}" stroke-width="3.6"/>
    <path d="{out_r}" stroke="#3D85A1" stroke-width="1.8"/>
  </g>"""
        return cel_heart_svg("#4CA4C4", "#2B6A85", "#9EE6F7", extra_back=ripples)

    if kind == "low":
        return cel_heart_svg("#F0AE35", "#C27518", "#FFE68A", extra_back=bolts_svg("#F2BA38"))

    if kind == "medium":
        bolts = f'{sparks_svg("#F2B83B", "#FFF099")}{bolts_svg("#F28530")}'
        return cel_heart_svg("#EB6834", "#B33916", "#FFB57A", extra_back=bolts)

    bolts = f'{sparks_svg("#F2BE42", "#FFF4A8")}{bolts_svg("#F05632")}'
    crack = f"""
  <path d="M31.0 7.4 L36.0 7.4 L32.6 13.8 L36.8 13.8 L29.4 24.6 L31.6 16.4 L27.6 16.4 Z" fill="{INK}"/>
  <path d="M31.7 8.4 L34.4 8.4 L31.9 13.8 L35.0 13.8 L30.7 21.4 L32.0 15.8 L29.2 15.8 Z" fill="#FFE680"/>"""
    return cel_heart_svg("#E3304F", "#9E122C", "#FF8FA3", extra_back=bolts, extra_front=crack)


def sun_event_svg(sunrise):
    chevron = (
        f'<polygon points="12.0,1.4 17.6,7.0 14.9,7.0 12.0,4.1 9.1,7.0 6.4,7.0" fill="#FFE073" stroke="{INK}" stroke-width="1.4" stroke-linejoin="miter"/>'
        if sunrise
        else f'<polygon points="12.0,7.4 17.6,1.8 14.9,1.8 12.0,4.7 9.1,1.8 6.4,1.8" fill="#ED972E" stroke="{INK}" stroke-width="1.4" stroke-linejoin="miter"/>'
    )
    return f"""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 20">
  {chevron}
  <path d="M5.2 15.2 A6.8 6.8 0 0 1 18.8 15.2 Z" fill="#F2AE30" stroke="{INK}" stroke-width="1.8" stroke-linejoin="miter"/>
  <path d="M7.5 13.8 A4.8 4.8 0 0 1 13.6 9.8" fill="none" stroke="#FFF0A6" stroke-width="1.8" stroke-linecap="square"/>
  <rect x="1.6" y="15.0" width="20.8" height="3.2" fill="#EBA42E" stroke="{INK}" stroke-width="1.6"/>
</svg>"""


def wave_svg():
    return f"""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 28 24">
  <defs>
    <clipPath id="wc"><path d="M2.2 17.4 C5.0 15.2 6.6 9.2 10.2 5.4 C13.0 2.6 17.0 2.2 19.6 4.4 C21.2 5.8 21.4 8.0 19.8 9.2 C18.6 7.8 16.6 7.4 15.0 8.6 C13.4 9.8 13.2 12.6 14.8 14.4 C16.4 16.2 19.6 17.0 25.8 17.0 L25.8 21.4 L2.2 21.4 Z"/></clipPath>
  </defs>
  <g transform="translate(1.4 1.4)">
    <path d="M2.2 17.4 C5.0 15.2 6.6 9.2 10.2 5.4 C13.0 2.6 17.0 2.2 19.6 4.4 C21.2 5.8 21.4 8.0 19.8 9.2 C18.6 7.8 16.6 7.4 15.0 8.6 C13.4 9.8 13.2 12.6 14.8 14.4 C16.4 16.2 19.6 17.0 25.8 17.0 L25.8 21.4 L2.2 21.4 Z" fill="#172A36"/>
  </g>
  <g clip-path="url(#wc)">
    <rect x="0" y="0" width="28" height="24" fill="#469FC0"/>
    <path d="M2 18 L26 17.5 L26 22 L2 22 Z" fill="#235F7D"/>
    <path d="M10.0 5.6 C12.8 3.0 16.8 2.6 19.2 4.6 C20.6 5.8 20.8 7.5 19.6 8.6 C18.4 7.2 16.2 6.6 14.4 7.5 C12.8 8.2 11.8 9.4 11.2 10.6 C11.0 8.8 11.4 7.2 12.8 6.0 Z" fill="#F5F9FC"/>
  </g>
  <path d="M2.2 17.4 C5.0 15.2 6.6 9.2 10.2 5.4 C13.0 2.6 17.0 2.2 19.6 4.4 C21.2 5.8 21.4 8.0 19.8 9.2 C18.6 7.8 16.6 7.4 15.0 8.6 C13.4 9.8 13.2 12.6 14.8 14.4 C16.4 16.2 19.6 17.0 25.8 17.0 L25.8 21.4 L2.2 21.4 Z" fill="none" stroke="{INK}" stroke-width="1.9" stroke-linejoin="miter"/>
</svg>"""


def mountains_svg():
    return f"""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 28 24">
  <polygon points="2.2,21.0 11.0,3.8 19.8,21.0" fill="#8C95A0"/>
  <polygon points="11.0,3.8 19.8,21.0 12.6,21.0" fill="#525A64"/>
  <polygon points="11.0,3.8 7.6,10.4 9.8,9.4 11.2,10.8 12.6,9.6 14.2,10.4" fill="#F5F7FA"/>
  <polygon points="2.2,21.0 11.0,3.8 19.8,21.0" fill="none" stroke="{INK}" stroke-width="1.9" stroke-linejoin="miter"/>
  <polygon points="11.4,21.0 18.8,8.4 26.2,21.0" fill="#7C8590"/>
  <polygon points="18.8,8.4 26.2,21.0 20.2,21.0" fill="#464E58"/>
  <polygon points="18.8,8.4 16.2,12.9 17.8,12.2 19.0,13.2 20.2,12.4 21.4,12.9" fill="#E8EEF4"/>
  <polygon points="11.4,21.0 18.8,8.4 26.2,21.0" fill="none" stroke="{INK}" stroke-width="1.9" stroke-linejoin="miter"/>
</svg>"""


def sky_disc(day):
    if not day:
        return f"""<g stroke-linejoin="round">
  <path d="M16.4 2.4 A9.7 9.7 0 1 0 22.8 17.1 A10.4 10.4 0 0 1 16.4 2.4Z" fill="#C2E9FF" stroke="{INK}" stroke-width="1.6"/>
  <path d="M7 8.6 C6.4 16.8 14.2 20.7 21 17.8 C14.2 24.9 3.6 18.4 7 8.6Z" fill="#5790B8"/>
  <path d="M20.2 5.2 L21.2 8.1 L24.1 9.1 L21.2 10.2 L20.2 13.0 L19.2 10.2 L16.3 9.1 L19.2 8.1Z" fill="#D9F3FF"/>
</g>"""
    rays = ''.join(
        f'<path transform="rotate({angle} 14 12)" d="M14 1.4 V3.6"/>' for angle in range(0, 360, 45)
    )
    return f"""<g stroke="#FFD257" stroke-width="2.3" stroke-linecap="round">{rays}</g>
  <circle cx="14" cy="12" r="7.8" fill="#FFBB2F" stroke="{INK}" stroke-width="1.5"/>
  <path d="M7.3 13.9 Q14.4 16.9 20.8 10.5 A7 7 0 0 1 7.3 13.9Z" fill="#EE8020"/>
  <path d="M8.8 11.6 A5.4 5.4 0 0 1 14 6.8" fill="none" stroke="#FFF5A7" stroke-width="2.1" stroke-linecap="round"/>"""


def sky_cloud(x, y, width, height, dark=False):
    face, shade, gleam = ("#909BA9", "#526173", "#C2CDDA") if dark else ("#EBEFF3", "#9AA8B8", "#FFFFFF")
    return f"""<g transform="translate({x} {y}) scale({width / 24} {height / 13})">
  <path d="M5.2 12 C-0.8 12 -0.5 4.7 5.3 4.5 C7.7 -0.6 15.9 -0.3 17.7 4.7 C24.4 3.1 25.2 12 19.2 12Z" fill="{face}" stroke="{INK}" stroke-width="1.6" vector-effect="non-scaling-stroke"/>
  <path d="M2.2 8.6 Q11.3 10.5 21.8 7.6 Q22.5 11.1 19 11.1 H5.1 Q2.8 11 2.2 8.6Z" fill="{shade}"/>
  <path d="M7.5 5.7 Q9.3 2.5 12.5 3" fill="none" stroke="{gleam}" stroke-width="1.8" stroke-linecap="round"/>
</g>"""


def sky_svg(kind):
    if kind == "cloud":
        layers = [sky_cloud(0.5, 4, 27, 16)]
    elif kind == "cloud-low":
        layers = [sky_cloud(2, 0, 24, 14), sky_cloud(0.5, 8, 27, 16, dark=True)]
    elif kind == "cloud-high":
        layers = [sky_cloud(1, 0, 26, 13), sky_cloud(1, 15, 14, 8)]
    else:
        disc, _, cover = kind.partition("-")
        shift = "translate(-1 0) scale(0.9)" if cover in ("60", "80") else "translate(-1 0)" if cover else ""
        layers = [f'<g transform="{shift}">{sky_disc(disc == "sun")}</g>']
        if cover in ("20", "40", "80"):
            layers.append(sky_cloud(13, 1, 15, 9))
        if cover == "40":
            layers.append(sky_cloud(0, 14, 16, 10))
        if cover in ("60", "80"):
            layers.append(sky_cloud(1, 10, 26, 14))
    return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 28 24">{"".join(layers)}</svg>'


def rain_svg(heavy=True):
    drops = (
        f'<line x1="8.6" y1="17.2" x2="6.8" y2="22.0" stroke="{INK}" stroke-width="4.0" stroke-linecap="square"/>'
        '<line x1="8.6" y1="17.2" x2="6.8" y2="22.0" stroke="#5CBCE8" stroke-width="2.1" stroke-linecap="square"/>'
        f'<line x1="14.2" y1="17.2" x2="12.4" y2="22.6" stroke="{INK}" stroke-width="4.0" stroke-linecap="square"/>'
        '<line x1="14.2" y1="17.2" x2="12.4" y2="22.6" stroke="#5CBCE8" stroke-width="2.1" stroke-linecap="square"/>'
        f'<line x1="19.8" y1="17.2" x2="18.0" y2="22.0" stroke="{INK}" stroke-width="4.0" stroke-linecap="square"/>'
        '<line x1="19.8" y1="17.2" x2="18.0" y2="22.0" stroke="#5CBCE8" stroke-width="2.1" stroke-linecap="square"/>'
        if heavy
        else f'<line x1="11.0" y1="17.4" x2="9.4" y2="21.8" stroke="{INK}" stroke-width="4.0" stroke-linecap="square"/>'
        '<line x1="11.0" y1="17.4" x2="9.4" y2="21.8" stroke="#5CBCE8" stroke-width="2.1" stroke-linecap="square"/>'
        f'<line x1="17.4" y1="17.4" x2="15.8" y2="21.8" stroke="{INK}" stroke-width="4.0" stroke-linecap="square"/>'
        '<line x1="17.4" y1="17.4" x2="15.8" y2="21.8" stroke="#5CBCE8" stroke-width="2.1" stroke-linecap="square"/>'
    )
    cloud = "M7.6 15.2 C4.6 15.2 2.4 13.2 2.4 10.6 C2.4 8.3 4.1 6.4 6.4 6.1 C7.3 3.4 9.9 1.6 13.2 1.6 C16.8 1.6 19.8 4.1 20.3 7.4 C22.9 7.6 25.0 9.6 25.0 11.7 C25.0 13.8 23.1 15.2 20.6 15.2 Z"
    return f"""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 28 24">
  <defs><clipPath id="rc"><path d="{cloud}"/></clipPath></defs>
  {drops}
  <path d="{cloud}" fill="#ECEFF2"/>
  <g clip-path="url(#rc)">
    <path d="M2 11.2 C10 12.6 18 11.4 26 9.8 L26 16 L2 16 Z" fill="#AAB3BC"/>
    <path d="M7.6 6.8 C9.2 4.0 11.6 3.0 14.4 3.2" fill="none" stroke="#FFFFFF" stroke-width="1.8" stroke-linecap="round"/>
  </g>
  <path d="{cloud}" fill="none" stroke="{INK}" stroke-width="1.9" stroke-linejoin="round"/>
</svg>"""


def snow_svg():
    arms_ink = []
    arms_fill = []
    for deg in range(0, 360, 60):
        arms_ink.append(
            f'<g transform="rotate({deg} 14 12)">'
            f'<line x1="14" y1="12" x2="14" y2="2.8" stroke="{INK}" stroke-width="3.8" stroke-linecap="square"/>'
            f'<line x1="14" y1="6.4" x2="11.2" y2="4.2" stroke="{INK}" stroke-width="3.2" stroke-linecap="square"/>'
            f'<line x1="14" y1="6.4" x2="16.8" y2="4.2" stroke="{INK}" stroke-width="3.2" stroke-linecap="square"/>'
            "</g>"
        )
        arms_fill.append(
            f'<g transform="rotate({deg} 14 12)">'
            '<line x1="14" y1="12" x2="14" y2="2.8" stroke="#DCE5EE" stroke-width="1.9" stroke-linecap="square"/>'
            '<line x1="14" y1="6.4" x2="11.2" y2="4.2" stroke="#F7FAFC" stroke-width="1.5" stroke-linecap="square"/>'
            '<line x1="14" y1="6.4" x2="16.8" y2="4.2" stroke="#F7FAFC" stroke-width="1.5" stroke-linecap="square"/>'
            "</g>"
        )
    return f"""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 28 24">
  {"".join(arms_ink)}
  {"".join(arms_fill)}
  <polygon points="14,9.2 16.8,12 14,14.8 11.2,12" fill="#FFFFFF" stroke="{INK}" stroke-width="1.4"/>
</svg>"""


def fog_svg():
    return f"""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 28 24">
  <polygon points="2.0,4.2 19.6,4.2 18.2,8.0 2.0,8.0" fill="#DCE2E8" stroke="{INK}" stroke-width="1.6"/>
  <polygon points="8.4,10.0 26.0,10.0 24.6,13.8 7.0,13.8" fill="#B5BFC9" stroke="{INK}" stroke-width="1.6"/>
  <polygon points="3.2,15.8 20.4,15.8 19.0,19.6 3.2,19.6" fill="#929CA6" stroke="{INK}" stroke-width="1.6"/>
</svg>"""


def thunder_svg():
    return f"""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 28 24">
  <g transform="translate(1.4 1.4)">
    <path d="M16.6 1.8 L6.8 13.0 L12.8 13.0 L10.4 22.4 L21.0 10.6 L14.8 10.6 Z" fill="#47300D"/>
  </g>
  <path d="M16.6 1.8 L6.8 13.0 L12.8 13.0 L10.4 22.4 L21.0 10.6 L14.8 10.6 Z" fill="#F2B435"/>
  <path d="M16.6 1.8 L6.8 13.0 L12.8 13.0 L14.6 9.8 L15.6 5.2 Z" fill="#FFE88A"/>
  <path d="M16.6 1.8 L6.8 13.0 L12.8 13.0 L10.4 22.4 L21.0 10.6 L14.8 10.6 Z" fill="none" stroke="{INK}" stroke-width="1.9" stroke-linejoin="miter"/>
</svg>"""


def alarm_svg():
    return f"""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 20 20">
  <defs>
    <clipPath id="ac">
      <path d="M10 4.0 C6.6 4.0 4.6 6.4 4.6 9.6 L4.6 12.2 L2.6 14.4 L2.6 15.2 L17.4 15.2 L17.4 14.4 L15.4 12.2 L15.4 9.6 C15.4 6.4 13.4 4.0 10 4.0 Z"/>
    </clipPath>
  </defs>
  <rect x="8.4" y="1.4" width="3.2" height="2.8" fill="#E8A430" stroke="{INK}" stroke-width="1.3"/>
  <path d="M7.6 15.6 A2.4 2.4 0 0 0 12.4 15.6 Z" fill="#C97F1B" stroke="{INK}" stroke-width="1.4"/>
  <path d="M10 4.0 C6.6 4.0 4.6 6.4 4.6 9.6 L4.6 12.2 L2.6 14.4 L2.6 15.2 L17.4 15.2 L17.4 14.4 L15.4 12.2 L15.4 9.6 C15.4 6.4 13.4 4.0 10 4.0 Z" fill="#F0AE35"/>
  <g clip-path="url(#ac)">
    <path d="M12.6 4 L18 4 L18 16 L10.2 16 C12.4 13 13.4 9 12.6 4 Z" fill="#C47C1A"/>
    <path d="M6.4 11.4 L6.4 9.0 C6.4 6.9 7.6 5.6 9.2 5.4" fill="none" stroke="#FFF0A8" stroke-width="1.7" stroke-linecap="square"/>
  </g>
  <path d="M10 4.0 C6.6 4.0 4.6 6.4 4.6 9.6 L4.6 12.2 L2.6 14.4 L2.6 15.2 L17.4 15.2 L17.4 14.4 L15.4 12.2 L15.4 9.6 C15.4 6.4 13.4 4.0 10 4.0 Z" fill="none" stroke="{INK}" stroke-width="1.8" stroke-linejoin="miter"/>
</svg>"""


def barometer_svg():
    return f"""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 40 40">
  <circle cx="20.8" cy="21.0" r="16.6" fill="#2A3038"/>
  <circle cx="19.0" cy="19.0" r="16.6" fill="#8C97A4" stroke="{INK}" stroke-width="2.0"/>
  <circle cx="19.0" cy="19.0" r="13.2" fill="#F2EFE7" stroke="{INK}" stroke-width="1.6"/>
  <path d="M9.6 28.2 A13.2 13.2 0 0 0 28.4 9.8 A13.2 13.2 0 0 1 9.6 28.2 Z" fill="#D4DAE2"/>
  <rect x="17.8" y="5.8" width="2.4" height="4.4" fill="{INK}"/>
</svg>"""


def notif_bubble_svg(mode):
    bubble = (
        "M9.0 3.0 L51.0 3.0 L56.0 8.0 L56.0 31.0 L51.0 36.0 "
        "L28.5 36.0 L13.0 43.2 L16.0 36.0 "
        "L9.0 36.0 L4.0 31.0 L4.0 8.0 Z"
    )
    if mode == "connected":
        return f"""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 62 50">
  <defs><clipPath id="bc"><path d="{bubble}"/></clipPath></defs>
  <g transform="translate(3.0 3.0)">
    <path d="{bubble}" fill="#48525E" stroke="{INK}" stroke-width="1.8" stroke-linejoin="miter"/>
  </g>
  <path d="{bubble}" fill="#F2EDE2"/>
  <g clip-path="url(#bc)">
    <polygon points="56,13 56,48 4,48 4,31 44,31 50,25 50,13" fill="#C7D0DA"/>
    <polygon points="10,6.0 36,6.0 34,8.6 10,8.6" fill="#FFFFFF"/>
    <rect x="39" y="6.0" width="5.0" height="2.6" fill="#FFFFFF"/>
    <polyline points="7.5,15 7.5,9.5 11.2,6.4" fill="none" stroke="#FFFFFF" stroke-width="1.8"/>
  </g>
  <path d="{bubble}" fill="none" stroke="{INK}" stroke-width="2.4" stroke-linejoin="miter"/>
</svg>"""
    if mode == "dnd":
        return f"""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 62 50">
  <path d="{bubble}" fill="none" stroke="#8E97A2" stroke-width="2.0" stroke-dasharray="5.2 3.8" stroke-linecap="butt" stroke-linejoin="miter"/>
</svg>"""
    return f"""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 62 50">
  <path d="{bubble}" fill="none" stroke="#CFD6DF" stroke-width="2.2" stroke-linejoin="miter"/>
</svg>"""


def phone_offline_svg(aod=False):
    w_outer = "M2.4 9.0 A16.0 16.0 0 0 1 25.6 9.0 L22.6 12.0 A11.8 11.8 0 0 0 5.4 12.0 Z"
    w_mid = "M7.2 13.6 A9.4 9.4 0 0 1 20.8 13.6 L18.0 16.4 A5.6 5.6 0 0 0 10.0 16.4 Z"
    slash = "M4.6 20.4 L22.2 2.8 L24.8 5.4 L7.2 23.0 Z"
    if aod:
        return f"""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 30 26">
  <path d="M3.4 9.8 A14.6 14.6 0 0 1 24.6 9.8" fill="none" stroke="#F2EDE2" stroke-width="2.4" stroke-linecap="square"/>
  <path d="M8.0 14.2 A8.4 8.4 0 0 1 20.0 14.2" fill="none" stroke="#F2EDE2" stroke-width="2.4" stroke-linecap="square"/>
  <circle cx="14.0" cy="19.2" r="2.6" fill="#F2EDE2"/>
  <line x1="5.0" y1="21.0" x2="23.6" y2="3.0" stroke="#000000" stroke-width="4.6"/>
  <line x1="5.0" y1="21.0" x2="23.6" y2="3.0" stroke="#E58230" stroke-width="2.3" stroke-linecap="square"/>
</svg>"""
    return f"""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 30 26">
  <g transform="translate(1.8 1.8)">
    <path d="{w_outer}" fill="#2E3640"/>
    <path d="{w_mid}" fill="#2E3640"/>
    <circle cx="14.0" cy="19.2" r="3.2" fill="#2E3640"/>
  </g>
  <path d="{w_outer}" fill="#F2EDE2" stroke="{INK}" stroke-width="1.5" stroke-linejoin="miter"/>
  <path d="M4.4 8.0 A14.6 14.6 0 0 1 23.6 8.0" fill="none" stroke="#FFFFFF" stroke-width="1.6"/>
  <path d="{w_mid}" fill="#E2E7EC" stroke="{INK}" stroke-width="1.5" stroke-linejoin="miter"/>
  <path d="M8.8 13.0 A8.0 8.0 0 0 1 19.2 13.0" fill="none" stroke="#FFFFFF" stroke-width="1.4"/>
  <circle cx="14.0" cy="19.2" r="3.2" fill="#F2EDE2" stroke="{INK}" stroke-width="1.5"/>
  <circle cx="13.2" cy="18.4" r="1.1" fill="#FFFFFF"/>
  <path d="{slash}" fill="#000000" stroke="#000000" stroke-width="2.4" stroke-linejoin="miter"/>
  <path d="{slash}" fill="#E58230"/>
  <polygon points="5.1,20.2 22.0,3.3 22.6,3.9 5.7,20.8" fill="#FFCC78"/>
  <polygon points="6.9,21.9 23.7,5.1 24.4,5.5 7.3,22.6" fill="#B55514"/>
  <path d="{slash}" fill="none" stroke="{INK}" stroke-width="1.4" stroke-linejoin="miter"/>
</svg>"""


def shoe_svg():
    upper = (
        "M2.6 10.6 L3.2 4.8 L6.4 3.4 L9.2 6.0 L13.4 4.8 L16.2 7.8 "
        "L21.2 9.0 C22.4 9.3 22.8 10.6 22.6 11.8 L2.6 11.8 Z"
    )
    return f"""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 18">
  <defs><clipPath id="sc"><path d="{upper}"/></clipPath></defs>
  <g transform="translate(1.2 1.4)">
    <path d="M2.6 10.6 L3.2 4.8 L6.4 3.4 L9.2 6.0 L13.4 4.8 L16.2 7.8 L21.2 9.0 C22.4 9.3 22.8 10.6 22.6 14.2 L2.2 14.2 Z" fill="#232930"/>
  </g>
  <path d="{upper}" fill="#F4F0E6"/>
  <g clip-path="url(#sc)">
    <polygon points="2,3 9.5,3 7.5,12 2,12" fill="#E86E56"/>
    <polygon points="2,8.5 8.2,8.5 7.5,12 2,12" fill="#94452C"/>
    <polygon points="10.2,11.8 13.6,6.8 15.8,7.4 13.0,11.8" fill="#E86E56"/>
    <path d="M16.4 8.2 L21.6 9.5" stroke="#FFFFFF" stroke-width="1.3" stroke-linecap="square"/>
  </g>
  <path d="{upper}" fill="none" stroke="{INK}" stroke-width="1.6" stroke-linejoin="miter"/>
  <polygon points="2.0,11.6 22.6,11.6 22.2,14.6 2.2,14.6" fill="#D4DCE4" stroke="{INK}" stroke-width="1.6" stroke-linejoin="miter"/>
  <line x1="3.4" y1="13.5" x2="21.0" y2="13.5" stroke="#8C96A2" stroke-width="1.1"/>
  <line x1="11.6" y1="5.2" x2="12.8" y2="6.8" stroke="{INK}" stroke-width="1.3"/>
  <line x1="14.0" y1="6.1" x2="15.1" y2="7.5" stroke="{INK}" stroke-width="1.3"/>
</svg>"""


def recovery_dial_svg():
    return f"""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 36 36">
  <circle cx="19.0" cy="19.2" r="15.8" fill="#2A3038"/>
  <circle cx="17.0" cy="17.0" r="15.8" fill="#9AA5B2"/>
  <path d="M5.6 5.6 A15.8 15.8 0 0 0 28.4 28.4 A15.8 15.8 0 0 1 5.6 5.6 Z" fill="#5D6774"/>
  <path d="M6.0 28.0 A15.8 15.8 0 0 1 28.0 6.0 L25.8 8.2 A12.8 12.8 0 0 0 8.2 25.8 Z" fill="#E6ECF2"/>
  <circle cx="17.0" cy="17.0" r="15.8" fill="none" stroke="{INK}" stroke-width="1.7"/>
  <circle cx="17.0" cy="17.0" r="13.6" fill="#181E26" stroke="{INK}" stroke-width="1.3"/>
  <circle cx="17.0" cy="17.0" r="8.4" fill="#F2EFE7" stroke="{INK}" stroke-width="1.7"/>
  <path d="M11.1 22.9 A8.4 8.4 0 0 0 22.9 11.1 A8.4 8.4 0 0 1 11.1 22.9 Z" fill="#CFD6DF"/>
  <polygon points="13.5,12.3 20.5,12.3 18.0,17.0 20.5,21.7 13.5,21.7 16.0,17.0" fill="{INK}"/>
  <polygon points="14.9,13.2 19.1,13.2 17.0,16.0" fill="#F7F4EC"/>
  <polygon points="17.0,18.0 19.2,20.8 14.8,20.8" fill="#EDA62E"/>
  <rect x="12.7" y="11.4" width="8.6" height="1.7" fill="{INK}"/>
  <rect x="12.7" y="20.9" width="8.6" height="1.7" fill="{INK}"/>
</svg>"""


def star_goal_svg():
    pts = "8.0,1.2 10.0,5.2 14.4,5.8 11.2,8.9 12.0,13.4 8.0,11.2 4.0,13.4 4.8,8.9 1.6,5.8 6.0,5.2"
    return f"""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 16 16">
  <g transform="translate(1.2 1.2)">
    <polygon points="{pts}" fill="#3D290D"/>
  </g>
  <polygon points="{pts}" fill="#F5BC3B"/>
  <polygon points="8.0,1.2 10.0,5.2 14.4,5.8 11.2,8.9 12.0,13.4 8.0,11.2" fill="#D4841A"/>
  <polygon points="8.0,2.4 6.6,5.6 3.2,6.0 6.2,7.4 8.0,5.4" fill="#FFF1A8"/>
  <polygon points="{pts}" fill="none" stroke="{INK}" stroke-width="1.6" stroke-linejoin="miter"/>
</svg>"""


def mini_bolt_svg(light, dark):
    return f"""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 14 18">
  <path d="M9.0 1.0 L1.8 9.8 L6.4 9.8 L4.8 17.0 L12.2 7.8 L7.6 7.8 Z" fill="{light}"/>
  <path d="M7.6 7.8 L12.2 7.8 L4.8 17.0 L6.4 9.8 Z" fill="{dark}"/>
  <path d="M9.0 1.0 L1.8 9.8 L6.4 9.8 L4.8 17.0 L12.2 7.8 L7.6 7.8 Z" fill="none" stroke="{INK}" stroke-width="1.2" stroke-linejoin="miter"/>
</svg>"""


def main():
    for kind in ("null", "rest", "low", "medium", "high"):
        render_svg(stress_svg(kind), 80, 38, f"stress-{kind}.png")
    render_svg(sun_event_svg(True), 24, 20, "sun-rise.png")
    render_svg(sun_event_svg(False), 24, 20, "sun-set.png")
    render_svg(sun_event_svg(True), 36, 30, "light-sun-rise.png")
    render_svg(sun_event_svg(False), 36, 30, "light-sun-set.png")
    render_svg(wave_svg(), 28, 24, "sea-wave.png")
    render_svg(mountains_svg(), 28, 24, "mountains.png")
    for disc in ("sun", "moon"):
        for suffix in ("", "-20", "-40", "-60", "-80"):
            kind = disc + suffix
            render_svg(sky_svg(kind), 28, 24, f"weather-{kind}.png")
    for kind in ("cloud", "cloud-low", "cloud-high"):
        render_svg(sky_svg(kind), 28, 24, f"weather-{kind}.png")
    render_svg(rain_svg(True), 28, 24, "weather-rain.png")
    render_svg(rain_svg(False), 28, 24, "weather-rain-light.png")
    render_svg(snow_svg(), 28, 24, "weather-snow.png")
    render_svg(fog_svg(), 28, 24, "weather-fog.png")
    render_svg(thunder_svg(), 28, 24, "weather-thunder.png")
    render_svg(alarm_svg(), 20, 20, "alarm.png")
    render_svg(barometer_svg(), 38, 38, "barometer-dial.png")
    render_svg(notif_bubble_svg("connected"), 60, 48, "notif-bubble.png")
    render_svg(notif_bubble_svg("aod"), 60, 48, "notif-aod.png")
    render_svg(notif_bubble_svg("dnd"), 60, 48, "notif-dnd.png")
    render_svg(phone_offline_svg(), 30, 26, "phone-offline.png")
    render_svg(phone_offline_svg(aod=True), 30, 26, "phone-offline-aod.png")
    render_svg(shoe_svg(), 34, 26, "steps-shoe.png")
    render_svg(recovery_dial_svg(), 36, 36, "recovery-dial.png")
    render_svg(star_goal_svg(), 15, 15, "star-goal.png")
    render_svg(mini_bolt_svg("#9BE8FA", "#4DB4D4"), 25, 32, "bolt-cyan.png")
    render_svg(mini_bolt_svg("#FAD678", "#D98324"), 25, 32, "bolt-amber.png")
    render_svg(mini_bolt_svg("#F26D7F", "#C42942"), 25, 32, "bolt-crimson.png")
    render_svg(mini_bolt_svg("#A2ABB5", "#656E78"), 25, 32, "bolt-slate.png")


if __name__ == "__main__":
    main()
