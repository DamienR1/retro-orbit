"""Build the Retro Orbit boot artwork (GRUB menu + Plymouth splash) for every theme.

Run from the repo root:  python3 boot/generate.py
Needs rsvg-convert, numpy, matplotlib and Pillow. Output is committed, so the laptop
doesn't need any of these.

  boot/grub/<File>/      background.png, select_w.png, select_c.png, select_e.png
  boot/plymouth/<File>/  bg.png, badge.png, rocket.png, dot_on.png, dot_off.png,
                         text.png, entry.png, bullet.png
"""
import os
import subprocess
import sys

from PIL import Image, ImageEnhance

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path.insert(0, os.path.join(ROOT, "wallpapers"))
import generate as wall  # noqa: E402  (wallpapers/generate.py)

FILES = {"orbit": "Retro-Orbit", "expedition": "Retro-Expedition", "red-planet": "Retro-Red-Planet",
         "nebula": "Retro-Nebula", "aurora": "Retro-Aurora", "earthrise": "Retro-Earthrise",
         "solar": "Retro-Solar", "stardust": "Retro-Stardust", "eclipse": "Retro-Eclipse"}


def palette(key):
    vals = {}
    for line in open(os.path.join(ROOT, "themes", f"{key}.palette")):
        line = line.strip()
        if "=" in line and not line.startswith("#"):
            k, v = line.split("=", 1)
            vals[k] = v.strip('"')
    return vals


def svg_png(svg, path, w, h):
    subprocess.run(["rsvg-convert", "-w", str(w), "-h", str(h), "-o", path], input=svg.encode(), check=True)


# ---------------------------------------------------------------- GRUB
def grub(key, p, t):
    out = os.path.join(HERE, "grub", FILES[key])
    os.makedirs(out, exist_ok=True)
    wallimg = Image.open(os.path.join(ROOT, "wallpapers", f"{key}.png")).convert("RGB")
    ImageEnhance.Brightness(wallimg).enhance(0.62).save(os.path.join(out, "background.png"), optimize=True)
    H = 40  # must match item_height in theme.txt
    fill, ol, dot = p["BAR_BG"], p["BAR_OUTLINE"], p["BAR_ACTIVE"]
    w = f"""<svg xmlns="http://www.w3.org/2000/svg" width="34" height="{H}">
<path d="M34 1.5 H20 A18.5 18.5 0 0 0 20 {H-1.5} H34 Z" fill="{fill}" stroke="{ol}" stroke-width="3"/>
<rect x="31" y="3" width="4" height="{H-6}" fill="{fill}"/>
<circle cx="22" cy="{H/2}" r="5.5" fill="{dot}"/></svg>"""
    e = f"""<svg xmlns="http://www.w3.org/2000/svg" width="22" height="{H}">
<path d="M0 1.5 H3.5 A18.5 18.5 0 0 1 3.5 {H-1.5} H0 Z" fill="{fill}" stroke="{ol}" stroke-width="3"/>
<rect x="-1" y="3" width="3" height="{H-6}" fill="{fill}"/></svg>"""
    c = f"""<svg xmlns="http://www.w3.org/2000/svg" width="8" height="{H}">
<rect width="8" height="{H}" fill="{fill}"/><rect width="8" height="3" fill="{ol}"/>
<rect y="{H-3}" width="8" height="3" fill="{ol}"/></svg>"""
    svg_png(w, os.path.join(out, "select_w.png"), 34, H)
    svg_png(e, os.path.join(out, "select_e.png"), 22, H)
    svg_png(c, os.path.join(out, "select_c.png"), 8, H)


# ---------------------------------------------------------------- Plymouth
# Rocket path (1080p pixels): must match the bezier in retro-orbit.script
P0, P1, P2 = (230, 1026), (384, 670), (770, 465)


def plymouth(key, p, t):
    out = os.path.join(HERE, "plymouth", FILES[key])
    os.makedirs(out, exist_ok=True)
    # plain starfield + contours (no stripes/badge — the badge sits in the middle instead)
    full = wall.build(key)
    # everything before the stripe polygons
    plain = full.split("<polygon")[0]
    trail = (f'<path d="M {P0[0]} {P0[1]} Q {P1[0]} {P1[1]} {P2[0]} {P2[1]}" fill="none" '
             f'stroke="{t["ink"]}" stroke-opacity="0.5" stroke-width="5" stroke-dasharray="10 18" stroke-linecap="round"/>')
    svg_png(plain + trail + "</svg>", os.path.join(out, "bg.png"), 1920, 1080)
    ImageEnhance.Brightness(Image.open(os.path.join(out, "bg.png")).convert("RGB")).enhance(0.8).save(
        os.path.join(out, "bg.png"), optimize=True)

    # badge, 300x300, transparent around it
    s = t["stripes"]
    badge = f"""<svg xmlns="http://www.w3.org/2000/svg" width="300" height="300" viewBox="0 0 300 300">
<defs><clipPath id="c"><circle cx="150" cy="150" r="128"/></clipPath></defs>
<circle cx="150" cy="150" r="146" fill="{t['ring']}"/>
<circle cx="150" cy="150" r="128" fill="{t['badge']}"/>
<g clip-path="url(#c)"><circle cx="150" cy="350" r="134" fill="{s[1]}"/><circle cx="150" cy="350" r="118" fill="{s[2]}"/><circle cx="150" cy="350" r="102" fill="{s[3]}"/></g>
<path d="M150 58 l9 22 l22 9 l-22 9 l-9 22 l-9 -22 l-22 -9 l22 -9 Z" fill="{t['ink']}"/>
<text x="150" y="176" text-anchor="middle" font-family="DejaVu Sans" font-weight="bold" font-size="48" letter-spacing="4" fill="{t['ink']}">ORBIT</text>
</svg>"""
    svg_png(badge, os.path.join(out, "badge.png"), 300, 300)
    # early-boot splash (replaces the Arch logo the kernel image shows before Plymouth):
    # the same badge on black, as a 24-bit BMP for systemd-stub
    b = Image.open(os.path.join(out, "badge.png")).convert("RGBA")
    sp = Image.new("RGB", b.size, (0, 0, 0)); sp.paste(b, (0, 0), b)
    sp.save(os.path.join(out, "splash.bmp"), "BMP")

    rocket = f"""<svg xmlns="http://www.w3.org/2000/svg" width="44" height="92" viewBox="-22 -40 44 92">
<path d="M-11 22 L-11 -8 Q0 -40 11 -8 L11 22 Z" fill="{t['ink']}"/>
<circle cx="0" cy="-6" r="5" fill="{t['badge']}"/>
<path d="M-11 8 L-21 28 L-11 22 Z M11 8 L21 28 L11 22 Z" fill="{s[3]}"/>
<path d="M-8 22 L0 48 L8 22 Z" fill="{s[1]}"/><path d="M-4 22 L0 36 L4 22 Z" fill="{s[2]}"/></svg>"""
    svg_png(rocket, os.path.join(out, "rocket.png"), 44, 92)

    for name, fill, op in (("dot_on", t["ink"], 1), ("dot_off", t["ink"], 0.25)):
        svg_png(f'<svg xmlns="http://www.w3.org/2000/svg" width="20" height="20"><circle cx="10" cy="10" r="9" '
                f'fill="{fill}" fill-opacity="{op}"/></svg>', os.path.join(out, f"{name}.png"), 20, 20)
    svg_png(f'<svg xmlns="http://www.w3.org/2000/svg" width="260" height="40"><text x="130" y="28" text-anchor="middle" '
            f'font-family="DejaVu Sans Mono" font-weight="bold" font-size="24" fill="{t["ink"]}">Launching…</text></svg>',
            os.path.join(out, "text.png"), 260, 40)
    # password pill (only shown if the disk ever asks for a password)
    svg_png(f'<svg xmlns="http://www.w3.org/2000/svg" width="380" height="64"><rect x="3" y="3" width="374" height="58" '
            f'rx="29" fill="{p["BAR_BG"]}" stroke="{p["BAR_OUTLINE"]}" stroke-width="5"/></svg>',
            os.path.join(out, "entry.png"), 380, 64)
    svg_png(f'<svg xmlns="http://www.w3.org/2000/svg" width="16" height="16"><circle cx="8" cy="8" r="7" '
            f'fill="{p["BAR_FG"]}"/></svg>', os.path.join(out, "bullet.png"), 16, 16)


if __name__ == "__main__":
    for key in FILES:
        p, t = palette(key), wall.THEMES[key]
        grub(key, p, t)
        plymouth(key, p, t)
        print("built", FILES[key])
