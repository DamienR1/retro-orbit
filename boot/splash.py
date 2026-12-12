"""Boot splash images: the retro 4-point star (plus a soft glow for its pulse) and the loading squares,
on the theme's darkest shade. One set per theme, written into boot/plymouth/<File>/ and, so the retro
design's overlay carries the same files, variants/retro/boot/plymouth/<File>/.

    python3 boot/splash.py        (needs rsvg-convert and ImageMagick; output is committed)
"""
import os, re, subprocess

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
STAR = "M 110 52 l 5.4 13.5 l 13.5 5.4 l -13.5 5.4 l -5.4 13.5 l -5.4 -13.5 l -13.5 -5.4 l 13.5 -5.4 Z"  # 37.8 x 37.8 box at (91.1, 52)
STAR_PX = 252     # star size at 1080p; the script scales by screen height
GLOW_PX = 420     # glow canvas: room for the blur around a pulsing star
SQ_PX = 27        # loading square, 3 px outline


def palette(key):
    vals = dict(re.findall(r'^([A-Z_0-9]+)="([^"]*)"', open(os.path.join(ROOT, "themes", key + ".palette")).read(), re.M))
    return vals


def deep(hexc):  # same as lib/ascii_planet.py: background colour at 45 %
    return "#" + "".join(f"{round(int(hexc[i:i + 2], 16) * 0.45):02X}" for i in (1, 3, 5))


def png(svg, path, w, h):
    subprocess.run(["rsvg-convert", "-w", str(w), "-h", str(h), "-o", path], input=svg.encode(), check=True)


def star_svg(size, color, pad=0):
    box = size + 2 * pad
    k = size / 37.8
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{box}" height="{box}" viewBox="0 0 {box} {box}">'
            f'<path d="{STAR}" fill="{color}" transform="translate({pad - 91.1 * k:.2f} {pad - 52 * k:.2f}) scale({k:.4f})"/></svg>')


def build(key, out):
    p = palette(key)
    os.makedirs(out, exist_ok=True)
    d = deep(p["BG"])
    png(f'<svg xmlns="http://www.w3.org/2000/svg" width="64" height="36"><rect width="64" height="36" fill="{d}"/></svg>',
        os.path.join(out, "bg.png"), 1920, 1080)
    png(star_svg(STAR_PX, p["FG"]), os.path.join(out, "star.png"), STAR_PX, STAR_PX)
    # glow: the star in the accent colour, blurred, on a bigger transparent canvas
    tmp = os.path.join(out, "_glow.png")
    pad = (GLOW_PX - STAR_PX) // 2
    png(star_svg(STAR_PX, p["ACCENT"], pad), tmp, GLOW_PX, GLOW_PX)
    subprocess.run(["magick", tmp, "-channel", "A", "-blur", "0x26", "+channel", os.path.join(out, "star_glow.png")], check=True)
    os.remove(tmp)
    sq = lambda fill, stroke: (f'<svg xmlns="http://www.w3.org/2000/svg" width="{SQ_PX}" height="{SQ_PX}">'
                               f'<rect x="1.5" y="1.5" width="{SQ_PX - 3}" height="{SQ_PX - 3}" fill="{fill}" stroke="{stroke}" stroke-width="3"/></svg>')
    png(sq(p["ACCENT"], p["ACCENT"]), os.path.join(out, "sq_on.png"), SQ_PX, SQ_PX)
    png(sq("none", p["MUTED"]), os.path.join(out, "sq_off.png"), SQ_PX, SQ_PX)


if __name__ == "__main__":
    for f in sorted(os.listdir(os.path.join(ROOT, "themes"))):
        if not f.endswith(".palette"):
            continue
        key = f[:-8]; FILE = palette(key)["FILE"]
        for base in ("boot/plymouth", "variants/retro/boot/plymouth"):
            build(key, os.path.join(ROOT, base, FILE))
        print("built", FILE)
