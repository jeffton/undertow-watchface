"""Generate cel-shaded, ink-outlined 3D comic RGBA PNG icons for Instinct 3 AMOLED."""

from pathlib import Path
import subprocess
import tempfile

from PIL import Image

OUT = Path(__file__).resolve().parents[1] / "resources-amoled/drawables"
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

BOLT_LEFT = "M16.4 8.0 L8.8 8.0 L12.2 14.0 L7.4 14.0 L15.6 25.4 L13.4 16.8 L17.6 16.8 Z"
BOLT_RIGHT = "M47.6 8.0 L55.2 8.0 L51.8 14.0 L56.6 14.0 L48.4 25.4 L50.6 16.8 L46.4 16.8 Z"


def sparks_svg(fill, hi):
    return f"""
  <g stroke="{INK}" stroke-width="1.3" stroke-linejoin="round">
    <path d="M5.2 6.8 L7.2 9.4 L4.4 10.6 L2.6 8.2 Z" fill="{hi}"/>
    <path d="M6.8 19.6 L8.6 22.0 L5.8 23.8 L4.0 21.2 Z" fill="{fill}"/>
    <path d="M19.0 21.8 L20.8 23.6 L18.6 25.8 L16.8 23.8 Z" fill="{hi}"/>
    <path d="M58.8 6.8 L56.8 9.4 L59.6 10.6 L61.4 8.2 Z" fill="{hi}"/>
    <path d="M57.2 19.6 L55.4 22.0 L58.2 23.8 L60.0 21.2 Z" fill="{fill}"/>
    <path d="M45.0 21.8 L43.2 23.6 L45.4 25.8 L47.2 23.8 Z" fill="{hi}"/>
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
        ripples = f"""
  <g fill="none" stroke-linecap="round">
    <path d="M14.8 6.8 A14.5 14.5 0 0 0 14.8 23.2" stroke="{INK}" stroke-width="4.4"/>
    <path d="M14.8 6.8 A14.5 14.5 0 0 0 14.8 23.2" stroke="#6AC7E0" stroke-width="2.2"/>
    <path d="M49.2 6.8 A14.5 14.5 0 0 1 49.2 23.2" stroke="{INK}" stroke-width="4.4"/>
    <path d="M49.2 6.8 A14.5 14.5 0 0 1 49.2 23.2" stroke="#6AC7E0" stroke-width="2.2"/>
    <path d="M9.6 9.5 A19 19 0 0 0 9.6 20.5" stroke="{INK}" stroke-width="3.6"/>
    <path d="M9.6 9.5 A19 19 0 0 0 9.6 20.5" stroke="#3D85A1" stroke-width="1.8"/>
    <path d="M54.4 9.5 A19 19 0 0 1 54.4 20.5" stroke="{INK}" stroke-width="3.6"/>
    <path d="M54.4 9.5 A19 19 0 0 1 54.4 20.5" stroke="#3D85A1" stroke-width="1.8"/>
  </g>"""
        return cel_heart_svg("#4CA4C4", "#2B6A85", "#9EE6F7", extra_back=ripples)

    if kind == "low":
        bolts = f"""
  <g stroke="{INK}" stroke-width="1.8" stroke-linejoin="round">
    <path d="{BOLT_LEFT}" fill="#F2BA38"/>
    <path d="{BOLT_RIGHT}" fill="#F2BA38"/>
  </g>"""
        return cel_heart_svg("#F0AE35", "#C27518", "#FFE68A", extra_back=bolts)

    if kind == "medium":
        bolts = f"""
  {sparks_svg("#F2B83B", "#FFF099")}
  <g stroke="{INK}" stroke-width="1.8" stroke-linejoin="round">
    <path d="{BOLT_LEFT}" fill="#F28530"/>
    <path d="{BOLT_RIGHT}" fill="#F28530"/>
  </g>"""
        return cel_heart_svg("#EB6834", "#B33916", "#FFB57A", extra_back=bolts)

    bolts = f"""
  {sparks_svg("#F2BE42", "#FFF4A8")}
  <g stroke="{INK}" stroke-width="1.8" stroke-linejoin="round">
    <path d="{BOLT_LEFT}" fill="#F05632"/>
    <path d="{BOLT_RIGHT}" fill="#F05632"/>
  </g>"""
    crack = f"""
  <path d="M31.0 7.4 L36.0 7.4 L32.6 13.8 L36.8 13.8 L29.4 24.6 L31.6 16.4 L27.6 16.4 Z" fill="{INK}"/>
  <path d="M31.7 8.4 L34.4 8.4 L31.9 13.8 L35.0 13.8 L30.7 21.4 L32.0 15.8 L29.2 15.8 Z" fill="#FFE680"/>"""
    return cel_heart_svg("#E3304F", "#9E122C", "#FF8FA3", extra_back=bolts, extra_front=crack)


def sun_event_svg(sunrise):
    chevron = (
        f'<path d="M7.2 6.8 L12.0 2.0 L16.8 6.8" fill="none" stroke="{INK}" stroke-width="4.2" stroke-linecap="round" stroke-linejoin="round"/>'
        '<path d="M7.2 6.8 L12.0 2.0 L16.8 6.8" fill="none" stroke="#FFE073" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"/>'
        if sunrise
        else f'<path d="M7.2 2.4 L12.0 7.2 L16.8 2.4" fill="none" stroke="{INK}" stroke-width="4.2" stroke-linecap="round" stroke-linejoin="round"/>'
        '<path d="M7.2 2.4 L12.0 7.2 L16.8 2.4" fill="none" stroke="#ED972E" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"/>'
    )
    return f"""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 20">
  {chevron}
  <path d="M5.2 15.2 A6.8 6.8 0 0 1 18.8 15.2 Z" fill="#F2AE30" stroke="{INK}" stroke-width="1.9" stroke-linejoin="round"/>
  <path d="M7.4 13.8 A4.8 4.8 0 0 1 13.6 9.8" fill="none" stroke="#FFF0A6" stroke-width="1.8" stroke-linecap="round"/>
  <rect x="1.6" y="15.0" width="20.8" height="3.2" rx="1.6" fill="#EBA42E" stroke="{INK}" stroke-width="1.6"/>
</svg>"""


def wave_svg():
    return f"""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 28 24">
  <defs>
    <clipPath id="wc"><path d="M2.2 17.4 C5.0 15.2 6.6 9.2 10.2 5.4 C13.0 2.6 17.0 2.2 19.6 4.4 C21.2 5.8 21.4 8.0 19.8 9.2 C18.6 7.8 16.6 7.4 15.0 8.6 C13.4 9.8 13.2 12.6 14.8 14.4 C16.4 16.2 19.6 17.0 25.8 17.0 L25.8 20.6 C25.8 21.2 25.3 21.6 24.7 21.6 L3.2 21.6 C2.6 21.6 2.2 21.2 2.2 20.6 Z"/></clipPath>
  </defs>
  <g transform="translate(1.2 1.2)">
    <path d="M2.2 17.4 C5.0 15.2 6.6 9.2 10.2 5.4 C13.0 2.6 17.0 2.2 19.6 4.4 C21.2 5.8 21.4 8.0 19.8 9.2 C18.6 7.8 16.6 7.4 15.0 8.6 C13.4 9.8 13.2 12.6 14.8 14.4 C16.4 16.2 19.6 17.0 25.8 17.0 L25.8 20.6 L2.2 20.6 Z" fill="#172A36"/>
  </g>
  <g clip-path="url(#wc)">
    <rect x="0" y="0" width="28" height="24" fill="#469FC0"/>
    <path d="M2 18 L26 17.5 L26 22 L2 22 Z" fill="#235F7D"/>
    <path d="M10.0 5.6 C12.8 3.0 16.8 2.6 19.2 4.6 C20.6 5.8 20.8 7.5 19.6 8.6 C18.4 7.2 16.2 6.6 14.4 7.5 C12.8 8.2 11.8 9.4 11.2 10.6 C11.0 8.8 11.4 7.2 12.8 6.0 Z" fill="#F5F9FC"/>
  </g>
  <path d="M2.2 17.4 C5.0 15.2 6.6 9.2 10.2 5.4 C13.0 2.6 17.0 2.2 19.6 4.4 C21.2 5.8 21.4 8.0 19.8 9.2 C18.6 7.8 16.6 7.4 15.0 8.6 C13.4 9.8 13.2 12.6 14.8 14.4 C16.4 16.2 19.6 17.0 25.8 17.0 L25.8 20.6 C25.8 21.2 25.3 21.6 24.7 21.6 L3.2 21.6 C2.6 21.6 2.2 21.2 2.2 20.6 Z" fill="none" stroke="{INK}" stroke-width="1.9" stroke-linejoin="round"/>
</svg>"""


def mountains_svg():
    return f"""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 28 24">
  <polygon points="2.2,21.0 11.0,3.8 19.8,21.0" fill="#8C95A0"/>
  <polygon points="11.0,3.8 19.8,21.0 12.6,21.0" fill="#525A64"/>
  <polygon points="11.0,3.8 7.6,10.4 9.8,9.4 11.2,10.8 12.6,9.6 14.2,10.4" fill="#F5F7FA"/>
  <polygon points="2.2,21.0 11.0,3.8 19.8,21.0" fill="none" stroke="{INK}" stroke-width="1.9" stroke-linejoin="round"/>
  <polygon points="11.4,21.0 18.8,8.4 26.2,21.0" fill="#7C8590"/>
  <polygon points="18.8,8.4 26.2,21.0 20.2,21.0" fill="#464E58"/>
  <polygon points="18.8,8.4 16.2,12.9 17.8,12.2 19.0,13.2 20.2,12.4 21.4,12.9" fill="#E8EEF4"/>
  <polygon points="11.4,21.0 18.8,8.4 26.2,21.0" fill="none" stroke="{INK}" stroke-width="1.9" stroke-linejoin="round"/>
</svg>"""


def rain_svg(heavy=True):
    drops = (
        f'<line x1="8.6" y1="17.2" x2="6.8" y2="22.0" stroke="{INK}" stroke-width="4.0" stroke-linecap="round"/>'
        '<line x1="8.6" y1="17.2" x2="6.8" y2="22.0" stroke="#5CBCE8" stroke-width="2.1" stroke-linecap="round"/>'
        f'<line x1="14.2" y1="17.2" x2="12.4" y2="22.6" stroke="{INK}" stroke-width="4.0" stroke-linecap="round"/>'
        '<line x1="14.2" y1="17.2" x2="12.4" y2="22.6" stroke="#5CBCE8" stroke-width="2.1" stroke-linecap="round"/>'
        f'<line x1="19.8" y1="17.2" x2="18.0" y2="22.0" stroke="{INK}" stroke-width="4.0" stroke-linecap="round"/>'
        '<line x1="19.8" y1="17.2" x2="18.0" y2="22.0" stroke="#5CBCE8" stroke-width="2.1" stroke-linecap="round"/>'
        if heavy
        else f'<line x1="11.0" y1="17.4" x2="9.4" y2="21.8" stroke="{INK}" stroke-width="4.0" stroke-linecap="round"/>'
        '<line x1="11.0" y1="17.4" x2="9.4" y2="21.8" stroke="#5CBCE8" stroke-width="2.1" stroke-linecap="round"/>'
        f'<line x1="17.4" y1="17.4" x2="15.8" y2="21.8" stroke="{INK}" stroke-width="4.0" stroke-linecap="round"/>'
        '<line x1="17.4" y1="17.4" x2="15.8" y2="21.8" stroke="#5CBCE8" stroke-width="2.1" stroke-linecap="round"/>'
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
            f'<line x1="14" y1="12" x2="14" y2="2.8" stroke="{INK}" stroke-width="3.8" stroke-linecap="round"/>'
            f'<line x1="14" y1="6.4" x2="11.2" y2="4.2" stroke="{INK}" stroke-width="3.2" stroke-linecap="round"/>'
            f'<line x1="14" y1="6.4" x2="16.8" y2="4.2" stroke="{INK}" stroke-width="3.2" stroke-linecap="round"/>'
            "</g>"
        )
        arms_fill.append(
            f'<g transform="rotate({deg} 14 12)">'
            '<line x1="14" y1="12" x2="14" y2="2.8" stroke="#DCE5EE" stroke-width="1.9" stroke-linecap="round"/>'
            '<line x1="14" y1="6.4" x2="11.2" y2="4.2" stroke="#F7FAFC" stroke-width="1.5" stroke-linecap="round"/>'
            '<line x1="14" y1="6.4" x2="16.8" y2="4.2" stroke="#F7FAFC" stroke-width="1.5" stroke-linecap="round"/>'
            "</g>"
        )
    return f"""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 28 24">
  {"".join(arms_ink)}
  {"".join(arms_fill)}
  <circle cx="14" cy="12" r="2.6" fill="#FFFFFF" stroke="{INK}" stroke-width="1.4"/>
</svg>"""


def fog_svg():
    return f"""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 28 24">
  <rect x="2.4" y="4.2" width="17.8" height="3.8" rx="1.9" fill="#DCE2E8" stroke="{INK}" stroke-width="1.6"/>
  <rect x="7.6" y="10.0" width="18.0" height="3.8" rx="1.9" fill="#B5BFC9" stroke="{INK}" stroke-width="1.6"/>
  <rect x="3.6" y="15.8" width="17.2" height="3.8" rx="1.9" fill="#929CA6" stroke="{INK}" stroke-width="1.6"/>
</svg>"""


def thunder_svg():
    return f"""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 28 24">
  <g transform="translate(1.4 1.4)">
    <path d="M16.6 1.8 L6.8 13.0 L12.8 13.0 L10.4 22.4 L21.0 10.6 L14.8 10.6 Z" fill="#47300D"/>
  </g>
  <path d="M16.6 1.8 L6.8 13.0 L12.8 13.0 L10.4 22.4 L21.0 10.6 L14.8 10.6 Z" fill="#F2B435"/>
  <path d="M16.6 1.8 L6.8 13.0 L12.8 13.0 L14.6 9.8 L15.6 5.2 Z" fill="#FFE88A"/>
  <path d="M16.6 1.8 L6.8 13.0 L12.8 13.0 L10.4 22.4 L21.0 10.6 L14.8 10.6 Z" fill="none" stroke="{INK}" stroke-width="1.9" stroke-linejoin="round"/>
</svg>"""


def alarm_svg():
    return f"""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 20 20">
  <defs>
    <clipPath id="ac">
      <path d="M10 4.0 C6.6 4.0 4.6 6.4 4.6 9.6 L4.6 12.2 L2.8 14.2 C2.5 14.6 2.8 15.2 3.4 15.2 L16.6 15.2 C17.2 15.2 17.5 14.6 17.2 14.2 L15.4 12.2 L15.4 9.6 C15.4 6.4 13.4 4.0 10 4.0 Z"/>
    </clipPath>
  </defs>
  <circle cx="10" cy="2.8" r="1.7" fill="#E8A430" stroke="{INK}" stroke-width="1.4"/>
  <path d="M7.6 15.6 A2.4 2.4 0 0 0 12.4 15.6 Z" fill="#C97F1B" stroke="{INK}" stroke-width="1.4"/>
  <path d="M10 4.0 C6.6 4.0 4.6 6.4 4.6 9.6 L4.6 12.2 L2.8 14.2 C2.5 14.6 2.8 15.2 3.4 15.2 L16.6 15.2 C17.2 15.2 17.5 14.6 17.2 14.2 L15.4 12.2 L15.4 9.6 C15.4 6.4 13.4 4.0 10 4.0 Z" fill="#F0AE35"/>
  <g clip-path="url(#ac)">
    <path d="M12.6 4 L18 4 L18 16 L10.2 16 C12.4 13 13.4 9 12.6 4 Z" fill="#C47C1A"/>
    <path d="M6.4 11.4 L6.4 9.0 C6.4 6.9 7.6 5.6 9.2 5.4" fill="none" stroke="#FFF0A8" stroke-width="1.7" stroke-linecap="round"/>
  </g>
  <path d="M10 4.0 C6.6 4.0 4.6 6.4 4.6 9.6 L4.6 12.2 L2.8 14.2 C2.5 14.6 2.8 15.2 3.4 15.2 L16.6 15.2 C17.2 15.2 17.5 14.6 17.2 14.2 L15.4 12.2 L15.4 9.6 C15.4 6.4 13.4 4.0 10 4.0 Z" fill="none" stroke="{INK}" stroke-width="1.8" stroke-linejoin="round"/>
</svg>"""


def barometer_svg():
    return f"""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 48 48">
  <circle cx="25.2" cy="25.4" r="20.6" fill="#2A3038" stroke="{INK}" stroke-width="1.8"/>
  <circle cx="23.0" cy="23.0" r="20.4" fill="#8C96A2"/>
  <path d="M8.6 8.6 A20.4 20.4 0 0 0 37.4 37.4 A20.4 20.4 0 0 1 8.6 8.6 Z" fill="#58616C"/>
  <path d="M8.8 36.8 A20.4 20.4 0 0 1 36.8 8.8 L34.0 11.6 A16.4 16.4 0 0 0 11.6 34.0 Z" fill="#D5DCE4"/>
  <circle cx="23.0" cy="23.0" r="20.4" fill="none" stroke="{INK}" stroke-width="2.1"/>
  <circle cx="23.0" cy="23.0" r="15.8" fill="#F0EEE6" stroke="{INK}" stroke-width="1.8"/>
  <path d="M10.4 32.0 A15.8 15.8 0 0 0 35.6 14.0 A15.8 15.8 0 0 1 10.4 32.0 Z" fill="#D2D6DC"/>
  <path d="M12.2 17.0 A12.2 12.2 0 0 1 20.4 10.6" fill="none" stroke="#FFFFFF" stroke-width="2.2" stroke-linecap="round"/>
  <rect x="22.0" y="8.4" width="2.0" height="4.2" rx="1.0" fill="{INK}"/>
  <rect x="22.2" y="34.2" width="1.6" height="3.0" rx="0.8" fill="#6F7780"/>
  <rect x="8.6" y="22.2" width="3.0" height="1.6" rx="0.8" fill="#6F7780"/>
  <rect x="34.4" y="22.2" width="3.0" height="1.6" rx="0.8" fill="#6F7780"/>
</svg>"""


def notif_bubble_svg(mode):
    bubble = (
        "M15.0 3.0 L41.0 3.0 C47.6 3.0 52.4 7.8 52.4 14.2 L52.4 23.0 "
        "C52.4 29.4 47.6 34.2 41.0 34.2 L40.6 34.2 L46.2 41.4 L32.2 34.2 "
        "L15.0 34.2 C8.4 34.2 3.6 29.4 3.6 23.0 L3.6 14.2 C3.6 7.8 8.4 3.0 15.0 3.0 Z"
    )
    if mode == "connected":
        return f"""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 58 46">
  <defs><clipPath id="bc"><path d="{bubble}"/></clipPath></defs>
  <g transform="translate(2.6 2.6)">
    <path d="{bubble}" fill="#414954" stroke="{INK}" stroke-width="1.8" stroke-linejoin="round"/>
  </g>
  <path d="{bubble}" fill="#F6F3EB"/>
  <g clip-path="url(#bc)">
    <path d="M53 16 C51 28 42 33 24 33 L4 33 L4 44 L54 44 Z" fill="#D5DBE2"/>
    <path d="M11 6.4 L39 6.4" stroke="#FFFFFF" stroke-width="2.0" stroke-linecap="round"/>
  </g>
  <path d="{bubble}" fill="none" stroke="{INK}" stroke-width="2.2" stroke-linejoin="round"/>
</svg>"""
    if mode == "offline":
        return f"""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 58 46">
  <g transform="translate(2.6 2.6)">
    <path d="{bubble}" fill="#4A2D10" stroke="{INK}" stroke-width="1.8" stroke-linejoin="round"/>
  </g>
  <path d="{bubble}" fill="#17130E" stroke="#E89235" stroke-width="2.6" stroke-linejoin="round"/>
</svg>"""
    stroke = "#C8D0D8" if mode == "aod" else "#E89235"
    return f"""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 58 46">
  <path d="{bubble}" fill="none" stroke="{stroke}" stroke-width="2.2" stroke-linejoin="round"/>
</svg>"""


def streak_svg(right=False):
    transform = ' transform="translate(34 0) scale(-1 1)"' if right else ""
    return f"""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 34 18">
  <g{transform} stroke="{INK}" stroke-width="1.5" stroke-linejoin="round">
    <path d="M2.2 3.2 L31.6 1.6 C32.3 1.6 32.8 2.1 32.8 2.8 L32.8 4.8 C32.8 5.5 32.3 5.9 31.6 5.9 L7.4 5.4 C4.2 5.3 2.2 4.3 2.2 3.2 Z" fill="#6AC48E"/>
    <path d="M7.6 8.4 L31.6 7.3 C32.3 7.3 32.8 7.8 32.8 8.5 L32.8 10.3 C32.8 11.0 32.3 11.4 31.6 11.4 L12.0 10.8 C9.2 10.7 7.6 9.6 7.6 8.4 Z" fill="#4E9E6E"/>
    <path d="M14.2 13.6 L31.6 12.8 C32.3 12.8 32.8 13.3 32.8 14.0 L32.8 15.6 C32.8 16.2 32.3 16.6 31.6 16.6 L17.6 16.0 C15.4 15.9 14.2 14.8 14.2 13.6 Z" fill="#367550"/>
  </g>
  <g{transform} fill="none" stroke-linecap="round">
    <line x1="10.0" y1="3.1" x2="30.6" y2="2.8" stroke="#BDF2CF" stroke-width="1.1"/>
    <line x1="15.0" y1="8.6" x2="30.6" y2="8.4" stroke="#9CE3B6" stroke-width="1.0"/>
  </g>
</svg>"""


def pace_marker_svg(ahead):
    light, dark, rim = ("#FAD055", "#CC7F18", "#FFF3B0") if ahead else ("#A8B1BC", "#68717C", "#DCE3EB")
    return f"""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 18 14">
  <g transform="translate(1.2 1.3)">
    <path d="M2.4 1.8 L15.6 1.8 L9.0 11.2 Z" fill="#282E36"/>
  </g>
  <path d="M2.4 1.8 L15.6 1.8 L9.0 11.2 Z" fill="{light}"/>
  <path d="M9.0 1.8 L15.6 1.8 L9.0 11.2 Z" fill="{dark}"/>
  <line x1="4.0" y1="3.1" x2="9.0" y2="3.1" stroke="{rim}" stroke-width="1.3" stroke-linecap="round"/>
  <path d="M2.4 1.8 L15.6 1.8 L9.0 11.2 Z" fill="none" stroke="{INK}" stroke-width="1.8" stroke-linejoin="round"/>
</svg>"""


def star_goal_svg():
    pts = "8.0,1.2 10.0,5.2 14.4,5.8 11.2,8.9 12.0,13.4 8.0,11.2 4.0,13.4 4.8,8.9 1.6,5.8 6.0,5.2"
    return f"""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 16 16">
  <g transform="translate(1.0 1.1)">
    <polygon points="{pts}" fill="#3D290D"/>
  </g>
  <polygon points="{pts}" fill="#F5BC3B"/>
  <polygon points="8.0,1.2 10.0,5.2 14.4,5.8 11.2,8.9 12.0,13.4 8.0,11.2" fill="#D4841A"/>
  <polygon points="8.0,2.4 6.6,5.6 3.2,6.0 6.2,7.4 8.0,5.4" fill="#FFF1A8"/>
  <polygon points="{pts}" fill="none" stroke="{INK}" stroke-width="1.6" stroke-linejoin="round"/>
</svg>"""


def mini_bolt_svg(light, dark):
    return f"""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 14 18">
  <path d="M9.0 1.0 L1.8 9.8 L6.4 9.8 L4.8 17.0 L12.2 7.8 L7.6 7.8 Z" fill="{light}"/>
  <path d="M7.6 7.8 L12.2 7.8 L4.8 17.0 L6.4 9.8 Z" fill="{dark}"/>
  <path d="M9.0 1.0 L1.8 9.8 L6.4 9.8 L4.8 17.0 L12.2 7.8 L7.6 7.8 Z" fill="none" stroke="{INK}" stroke-width="1.2" stroke-linejoin="round"/>
</svg>"""


def main():
    for kind in ("null", "rest", "low", "medium", "high"):
        render_svg(stress_svg(kind), 64, 30, f"stress-{kind}.png")
    render_svg(sun_event_svg(True), 24, 20, "sun-rise.png")
    render_svg(sun_event_svg(False), 24, 20, "sun-set.png")
    render_svg(wave_svg(), 28, 24, "sea-wave.png")
    render_svg(mountains_svg(), 28, 24, "mountains.png")
    render_svg(rain_svg(True), 28, 24, "weather-rain.png")
    render_svg(rain_svg(False), 28, 24, "weather-rain-light.png")
    render_svg(snow_svg(), 28, 24, "weather-snow.png")
    render_svg(fog_svg(), 28, 24, "weather-fog.png")
    render_svg(thunder_svg(), 28, 24, "weather-thunder.png")
    render_svg(alarm_svg(), 20, 20, "alarm.png")
    render_svg(barometer_svg(), 48, 48, "barometer-dial.png")
    render_svg(notif_bubble_svg("connected"), 58, 46, "notif-bubble.png")
    render_svg(notif_bubble_svg("offline"), 58, 46, "notif-offline.png")
    render_svg(notif_bubble_svg("aod"), 58, 46, "notif-aod.png")
    render_svg(notif_bubble_svg("aod-offline"), 58, 46, "notif-aod-offline.png")
    render_svg(streak_svg(False), 34, 18, "wing-left.png")
    render_svg(streak_svg(True), 34, 18, "wing-right.png")
    render_svg(pace_marker_svg(False), 18, 14, "pace-behind.png")
    render_svg(pace_marker_svg(True), 18, 14, "pace-ahead.png")
    render_svg(star_goal_svg(), 16, 16, "star-goal.png")
    render_svg(mini_bolt_svg("#9BE8FA", "#4DB4D4"), 14, 18, "bolt-cyan.png")
    render_svg(mini_bolt_svg("#FAD678", "#D98324"), 14, 18, "bolt-amber.png")
    render_svg(mini_bolt_svg("#F26D7F", "#C42942"), 14, 18, "bolt-crimson.png")
    render_svg(mini_bolt_svg("#A2ABB5", "#656E78"), 14, 18, "bolt-slate.png")


if __name__ == "__main__":
    main()
