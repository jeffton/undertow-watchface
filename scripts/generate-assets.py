"""Generate smooth, anti-aliased RGBA PNG icons for Instinct 3 AMOLED via rsvg-convert."""

from pathlib import Path
import subprocess
import tempfile

from PIL import Image

OUT = Path(__file__).resolve().parents[1] / "resources-amoled/drawables"


def render_svg(svg, width, height, filename):
    OUT.mkdir(parents=True, exist_ok=True)
    oversample = 2
    with tempfile.TemporaryDirectory() as work:
        src = Path(work) / "icon.svg"
        big = Path(work) / "icon-2x.png"
        src.write_text(svg, encoding="utf-8")
        subprocess.run(
            ["rsvg-convert", "-w", str(width * oversample), "-h", str(height * oversample), "-o", str(big), str(src)],
            check=True,
        )
        with Image.open(big) as img:
            final = img.convert("RGBA").resize((width, height), Image.Resampling.LANCZOS)
            final.save(OUT / filename, optimize=True)


HEART_PATH = (
    "M32 26.2 "
    "C32 26.2 21.2 19.3 19.6 12.6 "
    "C18.5 8.1 21.8 4.4 26.0 4.4 "
    "C28.8 4.4 30.9 5.9 32.0 8.0 "
    "C33.1 5.9 35.2 4.4 38.0 4.4 "
    "C42.2 4.4 45.5 8.1 44.4 12.6 "
    "C42.8 19.3 32 26.2 32 26.2 Z"
)

BOLT_LEFT = "M16.2 8.2 L9.2 8.2 L12.4 14.2 L7.8 14.2 L15.6 25.4 L13.4 17.0 L17.6 17.0 Z"
BOLT_RIGHT = "M47.8 8.2 L54.8 8.2 L51.6 14.2 L56.2 14.2 L48.4 25.4 L50.6 17.0 L46.4 17.0 Z"

SPARKS_SVG = """
  <g fill="url(#sparkGrad)">
    <path d="M5.6 7.5 L7.0 9.8 L4.4 10.6 L3.2 8.5 Z" />
    <path d="M7.0 19.8 L8.5 22.0 L5.8 23.6 L4.5 21.3 Z" />
    <path d="M19.2 22.0 L20.8 23.6 L18.8 25.6 L17.4 23.8 Z" />
    <path d="M58.4 7.5 L57.0 9.8 L59.6 10.6 L60.8 8.5 Z" />
    <path d="M57.0 19.8 L55.5 22.0 L58.2 23.6 L59.5 21.3 Z" />
    <path d="M44.8 22.0 L43.2 23.6 L45.2 25.6 L46.6 23.8 Z" />
  </g>
"""


def stress_svg(kind):
    if kind == "null":
        return f"""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 30">
  <defs>
    <linearGradient id="hg" x1="25%" y1="10%" x2="75%" y2="95%">
      <stop offset="0%" stop-color="#949DA6"/>
      <stop offset="100%" stop-color="#58616B"/>
    </linearGradient>
  </defs>
  <path d="{HEART_PATH}" fill="url(#hg)"/>
</svg>"""

    if kind == "rest":
        return f"""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 30">
  <defs>
    <linearGradient id="hg" x1="20%" y1="5%" x2="80%" y2="95%">
      <stop offset="0%" stop-color="#7FD0E4"/>
      <stop offset="55%" stop-color="#489EB8"/>
      <stop offset="100%" stop-color="#296C85"/>
    </linearGradient>
  </defs>
  <g fill="none" stroke-linecap="round">
    <path d="M15.2 6.8 A14.5 14.5 0 0 0 15.2 23.2" stroke="#53A8C2" stroke-width="2.2" opacity="0.85"/>
    <path d="M48.8 6.8 A14.5 14.5 0 0 1 48.8 23.2" stroke="#53A8C2" stroke-width="2.2" opacity="0.85"/>
    <path d="M10.4 9.2 A19 19 0 0 0 10.4 20.8" stroke="#316F85" stroke-width="1.8" opacity="0.58"/>
    <path d="M53.6 9.2 A19 19 0 0 1 53.6 20.8" stroke="#316F85" stroke-width="1.8" opacity="0.58"/>
  </g>
  <path d="{HEART_PATH}" fill="url(#hg)"/>
  <ellipse cx="26.5" cy="9.5" rx="2.8" ry="1.6" transform="rotate(-25 26.5 9.5)" fill="#FFFFFF" opacity="0.25"/>
</svg>"""

    if kind == "low":
        return f"""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 30">
  <defs>
    <linearGradient id="hg" x1="20%" y1="5%" x2="80%" y2="95%">
      <stop offset="0%" stop-color="#F5CE6C"/>
      <stop offset="55%" stop-color="#E69E35"/>
      <stop offset="100%" stop-color="#C27218"/>
    </linearGradient>
    <linearGradient id="bg" x1="0%" y1="0%" x2="0%" y2="100%">
      <stop offset="0%" stop-color="#FCE492"/>
      <stop offset="100%" stop-color="#E5A232"/>
    </linearGradient>
  </defs>
  <path d="{BOLT_LEFT}" fill="url(#bg)"/>
  <path d="{BOLT_RIGHT}" fill="url(#bg)"/>
  <path d="{HEART_PATH}" fill="url(#hg)"/>
  <ellipse cx="26.5" cy="9.5" rx="2.8" ry="1.6" transform="rotate(-25 26.5 9.5)" fill="#FFFFFF" opacity="0.25"/>
</svg>"""

    if kind == "medium":
        return f"""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 30">
  <defs>
    <linearGradient id="hg" x1="20%" y1="5%" x2="80%" y2="95%">
      <stop offset="0%" stop-color="#F28F55"/>
      <stop offset="55%" stop-color="#E35D2E"/>
      <stop offset="100%" stop-color="#B33416"/>
    </linearGradient>
    <linearGradient id="bg" x1="0%" y1="0%" x2="0%" y2="100%">
      <stop offset="0%" stop-color="#FAD67A"/>
      <stop offset="100%" stop-color="#E87429"/>
    </linearGradient>
    <linearGradient id="sparkGrad" x1="0%" y1="0%" x2="0%" y2="100%">
      <stop offset="0%" stop-color="#FCECA8"/>
      <stop offset="100%" stop-color="#EDB94A"/>
    </linearGradient>
  </defs>
  {SPARKS_SVG}
  <path d="{BOLT_LEFT}" fill="url(#bg)"/>
  <path d="{BOLT_RIGHT}" fill="url(#bg)"/>
  <path d="{HEART_PATH}" fill="url(#hg)"/>
  <ellipse cx="26.5" cy="9.5" rx="2.8" ry="1.6" transform="rotate(-25 26.5 9.5)" fill="#FFFFFF" opacity="0.22"/>
</svg>"""

    return f"""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 30">
  <defs>
    <linearGradient id="hg" x1="20%" y1="5%" x2="80%" y2="95%">
      <stop offset="0%" stop-color="#F05972"/>
      <stop offset="55%" stop-color="#DC2646"/>
      <stop offset="100%" stop-color="#9E102B"/>
    </linearGradient>
    <linearGradient id="bg" x1="0%" y1="0%" x2="0%" y2="100%">
      <stop offset="0%" stop-color="#F7C768"/>
      <stop offset="100%" stop-color="#E84B2C"/>
    </linearGradient>
    <linearGradient id="sparkGrad" x1="0%" y1="0%" x2="0%" y2="100%">
      <stop offset="0%" stop-color="#FCF0B3"/>
      <stop offset="100%" stop-color="#F0C254"/>
    </linearGradient>
  </defs>
  {SPARKS_SVG}
  <path d="{BOLT_LEFT}" fill="url(#bg)"/>
  <path d="{BOLT_RIGHT}" fill="url(#bg)"/>
  <path d="{HEART_PATH}" fill="url(#hg)"/>
  <path d="M31.0 7.6 L35.8 7.6 L32.6 13.8 L36.6 13.8 L29.6 24.4 L31.6 16.4 L27.8 16.4 Z" fill="#0B0B0D"/>
  <path d="M31.6 8.3 L34.6 8.3 L31.9 14.0 L35.2 14.0 L30.6 21.8 L32.1 15.8 L29.0 15.8 Z" fill="#18050A"/>
</svg>"""


def sun_event_svg(sunrise):
    chevron = (
        '<path d="M7.2 6.2 L11.0 2.0 L14.8 6.2" fill="none" stroke="#F5D378" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"/>'
        if sunrise
        else '<path d="M7.2 2.4 L11.0 6.6 L14.8 2.4" fill="none" stroke="#E59835" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"/>'
    )
    return f"""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 22 18">
  <defs>
    <linearGradient id="sg" x1="0%" y1="0%" x2="0%" y2="100%">
      <stop offset="0%" stop-color="#F7DC88"/>
      <stop offset="100%" stop-color="#E59A2E"/>
    </linearGradient>
  </defs>
  {chevron}
  <path d="M4.6 14.4 A6.4 6.4 0 0 1 17.4 14.4 Z" fill="url(#sg)"/>
  <rect x="1.4" y="15.0" width="19.2" height="2.0" rx="1.0" fill="#E3A43B"/>
</svg>"""


def wave_svg():
    return """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 26 22">
  <defs>
    <linearGradient id="wg" x1="15%" y1="10%" x2="85%" y2="95%">
      <stop offset="0%" stop-color="#65C0D9"/>
      <stop offset="55%" stop-color="#3389AD"/>
      <stop offset="100%" stop-color="#1C5675"/>
    </linearGradient>
    <linearGradient id="foam" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" stop-color="#EDF8FC"/>
      <stop offset="100%" stop-color="#9BD9E8"/>
    </linearGradient>
  </defs>
  <path d="M1.5 16.5 C4.2 14.5 6.0 9.0 9.4 5.4 C12.0 2.7 15.8 2.2 18.2 4.2 C19.8 5.5 20.0 7.6 18.6 8.8 C17.5 7.4 15.6 7.0 14.1 8.1 C12.4 9.3 12.2 12.0 13.7 13.8 C15.2 15.6 18.2 16.3 24.5 16.3 L24.5 19.6 C24.5 20.1 24.1 20.5 23.6 20.5 L2.4 20.5 C1.9 20.5 1.5 20.1 1.5 19.6 Z" fill="url(#wg)"/>
  <path d="M9.6 5.6 C12.1 3.1 15.7 2.6 17.9 4.4 C19.2 5.4 19.4 7.0 18.4 8.1 C17.3 6.8 15.4 6.2 13.6 7.0 C12.2 7.6 11.2 8.7 10.6 9.8 C10.4 8.2 10.8 6.7 12.0 5.6 C11.1 5.6 10.2 5.9 9.6 5.6 Z" fill="url(#foam)"/>
</svg>"""


def mountains_svg():
    return """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 26 22">
  <defs>
    <linearGradient id="m1" x1="0%" y1="0%" x2="0%" y2="100%">
      <stop offset="0%" stop-color="#939CA6"/>
      <stop offset="100%" stop-color="#4D5660"/>
    </linearGradient>
    <linearGradient id="m2" x1="0%" y1="0%" x2="0%" y2="100%">
      <stop offset="0%" stop-color="#727B85"/>
      <stop offset="100%" stop-color="#363E47"/>
    </linearGradient>
  </defs>
  <path d="M1.2 19.5 L9.8 3.6 Q10.4 2.5 11.0 3.6 L19.6 19.5 Z" fill="url(#m1)"/>
  <path d="M10.4 3.4 L7.2 9.4 L9.2 8.4 L10.6 9.8 L12.0 8.5 L13.7 9.4 Z" fill="#F0F4F8"/>
  <path d="M10.5 19.5 L17.3 8.0 Q17.9 7.0 18.5 8.0 L25.0 19.5 Z" fill="url(#m2)"/>
  <path d="M17.9 7.8 L15.4 12.1 L17.0 11.4 L18.2 12.4 L19.4 11.5 L20.5 12.1 Z" fill="#E3E9EF"/>
</svg>"""


def rain_svg(heavy=True):
    drops = (
        '<line x1="8.2" y1="16.5" x2="6.6" y2="21.6" stroke="url(#dg)" stroke-width="2.1" stroke-linecap="round"/>'
        '<line x1="13.5" y1="16.5" x2="11.9" y2="22.4" stroke="url(#dg)" stroke-width="2.1" stroke-linecap="round"/>'
        '<line x1="18.8" y1="16.5" x2="17.2" y2="21.6" stroke="url(#dg)" stroke-width="2.1" stroke-linecap="round"/>'
        if heavy
        else '<line x1="10.4" y1="16.8" x2="9.0" y2="21.2" stroke="url(#dg)" stroke-width="2.0" stroke-linecap="round"/>'
        '<line x1="16.6" y1="16.8" x2="15.2" y2="21.2" stroke="url(#dg)" stroke-width="2.0" stroke-linecap="round"/>'
    )
    return f"""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 26 24">
  <defs>
    <linearGradient id="cg" x1="0%" y1="0%" x2="0%" y2="100%">
      <stop offset="0%" stop-color="#F2F5F8"/>
      <stop offset="100%" stop-color="#A8B1BA"/>
    </linearGradient>
    <linearGradient id="dg" x1="0%" y1="0%" x2="0%" y2="100%">
      <stop offset="0%" stop-color="#78C8EB"/>
      <stop offset="100%" stop-color="#358AC2"/>
    </linearGradient>
  </defs>
  <path d="M7.0 14.8 C4.2 14.8 2.2 12.9 2.2 10.4 C2.2 8.2 3.8 6.4 6.0 6.1 C6.8 3.4 9.3 1.6 12.4 1.6 C15.8 1.6 18.6 4.0 19.1 7.2 C21.6 7.4 23.6 9.3 23.6 11.4 C23.6 13.4 21.8 14.8 19.4 14.8 Z" fill="url(#cg)"/>
  {drops}
</svg>"""


def snow_svg():
    arms = []
    for deg in range(0, 360, 60):
        arms.append(
            f'<g transform="rotate({deg} 13 12)">'
            '<line x1="13" y1="12" x2="13" y2="2.6" stroke="url(#sg)" stroke-width="1.9" stroke-linecap="round"/>'
            '<line x1="13" y1="6.4" x2="10.4" y2="4.2" stroke="#DCE5ED" stroke-width="1.5" stroke-linecap="round"/>'
            '<line x1="13" y1="6.4" x2="15.6" y2="4.2" stroke="#DCE5ED" stroke-width="1.5" stroke-linecap="round"/>'
            "</g>"
        )
    return f"""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 26 24">
  <defs>
    <linearGradient id="sg" x1="0%" y1="0%" x2="0%" y2="100%">
      <stop offset="0%" stop-color="#F7FAFC"/>
      <stop offset="100%" stop-color="#B0BDC9"/>
    </linearGradient>
  </defs>
  {"".join(arms)}
  <circle cx="13" cy="12" r="2.2" fill="#F7FAFC"/>
</svg>"""


def fog_svg():
    return """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 26 24">
  <defs>
    <linearGradient id="f1" x1="0%" y1="0%" x2="100%" y2="0%">
      <stop offset="0%" stop-color="#9CA4AC" stop-opacity="0.6"/>
      <stop offset="30%" stop-color="#DFE4E9"/>
      <stop offset="100%" stop-color="#A8B0B8" stop-opacity="0.8"/>
    </linearGradient>
    <linearGradient id="f2" x1="0%" y1="0%" x2="100%" y2="0%">
      <stop offset="0%" stop-color="#A8B0B8" stop-opacity="0.8"/>
      <stop offset="65%" stop-color="#CCD2D8"/>
      <stop offset="100%" stop-color="#8B939C" stop-opacity="0.55"/>
    </linearGradient>
  </defs>
  <rect x="2.2" y="5.0" width="16.5" height="2.8" rx="1.4" fill="url(#f1)"/>
  <rect x="7.0" y="10.6" width="16.8" height="2.8" rx="1.4" fill="url(#f2)"/>
  <rect x="3.2" y="16.2" width="16.0" height="2.8" rx="1.4" fill="url(#f1)"/>
</svg>"""


def thunder_svg():
    return """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 26 24">
  <defs>
    <linearGradient id="tg" x1="20%" y1="0%" x2="80%" y2="100%">
      <stop offset="0%" stop-color="#FBE794"/>
      <stop offset="50%" stop-color="#F0BA3E"/>
      <stop offset="100%" stop-color="#DE8820"/>
    </linearGradient>
  </defs>
  <path d="M15.6 1.8 L6.2 13.0 L12.0 13.0 L9.8 22.4 L19.8 10.6 L13.8 10.6 Z" fill="url(#tg)"/>
</svg>"""


def alarm_svg():
    return """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 18 18">
  <defs>
    <linearGradient id="ag" x1="20%" y1="10%" x2="80%" y2="95%">
      <stop offset="0%" stop-color="#F2D27E"/>
      <stop offset="60%" stop-color="#D99E3A"/>
      <stop offset="100%" stop-color="#A6721F"/>
    </linearGradient>
  </defs>
  <circle cx="9" cy="2.6" r="1.4" fill="#D99E3A"/>
  <path d="M9 3.6 C5.8 3.6 4.0 5.9 4.0 8.8 L4.0 11.4 L2.4 13.2 C2.1 13.6 2.3 14.2 2.9 14.2 L15.1 14.2 C15.7 14.2 15.9 13.6 15.6 13.2 L14.0 11.4 L14.0 8.8 C14.0 5.9 12.2 3.6 9 3.6 Z" fill="url(#ag)"/>
  <path d="M7.1 15.0 A2.0 2.0 0 0 0 10.9 15.0 Z" fill="#D99E3A"/>
</svg>"""


def streak_svg(right=False):
    transform = ' transform="translate(30 0) scale(-1 1)"' if right else ""
    return f"""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 30 16">
  <defs>
    <linearGradient id="s1" x1="0%" y1="0%" x2="100%" y2="0%">
      <stop offset="0%" stop-color="#2E6B47" stop-opacity="0.12"/>
      <stop offset="52%" stop-color="#5EB880" stop-opacity="0.88"/>
      <stop offset="100%" stop-color="#9BE8B5" stop-opacity="1"/>
    </linearGradient>
    <linearGradient id="s2" x1="0%" y1="0%" x2="100%" y2="0%">
      <stop offset="0%" stop-color="#275E3E" stop-opacity="0.10"/>
      <stop offset="52%" stop-color="#50A872" stop-opacity="0.82"/>
      <stop offset="100%" stop-color="#84DCA3" stop-opacity="0.96"/>
    </linearGradient>
    <linearGradient id="s3" x1="0%" y1="0%" x2="100%" y2="0%">
      <stop offset="0%" stop-color="#215035" stop-opacity="0.10"/>
      <stop offset="55%" stop-color="#418F60" stop-opacity="0.75"/>
      <stop offset="100%" stop-color="#6DC78F" stop-opacity="0.90"/>
    </linearGradient>
  </defs>
  <g{transform}>
    <path d="M1.2 2.4 C8.0 1.4 18.0 1.2 28.4 1.2 C29.1 1.2 29.6 1.7 29.6 2.4 L29.6 3.6 C29.6 4.3 29.1 4.7 28.4 4.7 L6.2 4.3 C3.2 4.2 1.2 3.4 1.2 2.4 Z" fill="url(#s1)"/>
    <path d="M5.6 7.4 C11.5 6.5 19.6 6.3 28.4 6.3 C29.1 6.3 29.6 6.8 29.6 7.4 L29.6 8.5 C29.6 9.1 29.1 9.6 28.4 9.6 L10.2 9.2 C7.5 9.1 5.6 8.3 5.6 7.4 Z" fill="url(#s2)"/>
    <path d="M11.4 12.4 C16.0 11.6 22.0 11.4 28.4 11.4 C29.1 11.4 29.6 11.9 29.6 12.5 L29.6 13.4 C29.6 14.0 29.1 14.4 28.4 14.4 L15.2 14.0 C12.9 13.9 11.4 13.2 11.4 12.4 Z" fill="url(#s3)"/>
  </g>
</svg>"""


def pace_marker_svg(ahead):
    top, bot = ("#FCE38E", "#E3982B") if ahead else ("#9DA6B0", "#6B747E")
    return f"""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 14 10">
  <defs>
    <linearGradient id="pg" x1="0%" y1="0%" x2="0%" y2="100%">
      <stop offset="0%" stop-color="{top}"/>
      <stop offset="100%" stop-color="{bot}"/>
    </linearGradient>
  </defs>
  <path d="M2.2 1.2 L11.8 1.2 Q12.8 1.2 12.2 2.1 L7.6 8.4 Q7.0 9.2 6.4 8.4 L1.8 2.1 Q1.2 1.2 2.2 1.2 Z" fill="url(#pg)"/>
</svg>"""


def star_goal_svg():
    return """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 14 14">
  <defs>
    <linearGradient id="stg" x1="20%" y1="5%" x2="80%" y2="95%">
      <stop offset="0%" stop-color="#FCE596"/>
      <stop offset="55%" stop-color="#F0B13D"/>
      <stop offset="100%" stop-color="#D4841E"/>
    </linearGradient>
  </defs>
  <path d="M7.0 1.0 L8.7 4.6 L12.7 5.1 L9.7 7.8 L10.5 11.8 L7.0 9.8 L3.5 11.8 L4.3 7.8 L1.3 5.1 L5.3 4.6 Z" fill="url(#stg)" stroke-linejoin="round"/>
</svg>"""


def barometer_svg():
    return """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 44 44">
  <defs>
    <radialGradient id="dial" cx="35%" cy="30%" r="72%">
      <stop offset="0%" stop-color="#DCE1E6"/>
      <stop offset="65%" stop-color="#B0B8C0"/>
      <stop offset="100%" stop-color="#87909A"/>
    </radialGradient>
  </defs>
  <circle cx="22" cy="22" r="20.2" fill="url(#dial)" stroke="#525A63" stroke-width="1.5"/>
  <rect x="21.1" y="3.2" width="1.8" height="3.8" rx="0.9" fill="#2A3036" opacity="0.65"/>
</svg>"""


def mini_bolt_svg(top_color, bottom_color):
    return f"""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 12 16">
  <defs>
    <linearGradient id="mb" x1="0%" y1="0%" x2="0%" y2="100%">
      <stop offset="0%" stop-color="{top_color}"/>
      <stop offset="100%" stop-color="{bottom_color}"/>
    </linearGradient>
  </defs>
  <path d="M7.6 1.0 L2.0 8.8 L5.8 8.8 L4.4 15.0 L10.0 7.2 L6.2 7.2 Z" fill="url(#mb)"/>
</svg>"""


def main():
    for kind in ("null", "rest", "low", "medium", "high"):
        render_svg(stress_svg(kind), 64, 30, f"stress-{kind}.png")
    render_svg(sun_event_svg(True), 22, 18, "sun-rise.png")
    render_svg(sun_event_svg(False), 22, 18, "sun-set.png")
    render_svg(wave_svg(), 26, 22, "sea-wave.png")
    render_svg(mountains_svg(), 26, 22, "mountains.png")
    render_svg(rain_svg(True), 26, 24, "weather-rain.png")
    render_svg(rain_svg(False), 26, 24, "weather-rain-light.png")
    render_svg(snow_svg(), 26, 24, "weather-snow.png")
    render_svg(fog_svg(), 26, 24, "weather-fog.png")
    render_svg(thunder_svg(), 26, 24, "weather-thunder.png")
    render_svg(alarm_svg(), 18, 18, "alarm.png")
    render_svg(streak_svg(False), 30, 16, "wing-left.png")
    render_svg(streak_svg(True), 30, 16, "wing-right.png")
    render_svg(pace_marker_svg(False), 14, 10, "pace-behind.png")
    render_svg(pace_marker_svg(True), 14, 10, "pace-ahead.png")
    render_svg(star_goal_svg(), 14, 14, "star-goal.png")
    render_svg(barometer_svg(), 44, 44, "barometer-dial.png")
    render_svg(mini_bolt_svg("#80D0E6", "#3C9BB5"), 12, 16, "bolt-cyan.png")
    render_svg(mini_bolt_svg("#FAD678", "#E08826"), 12, 16, "bolt-amber.png")
    render_svg(mini_bolt_svg("#F06E80", "#CF2E46"), 12, 16, "bolt-crimson.png")
    render_svg(mini_bolt_svg("#9AA3AD", "#68717A"), 12, 16, "bolt-slate.png")


if __name__ == "__main__":
    main()
