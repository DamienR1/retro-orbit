"""ASCII ringed planet shared by the retro design: the still wallpaper (variants/make_retro.py)
and the animated wallpaper (live-wallpaper.sh, through ascii_planet_loop.py).

One full turn is 2*pi of phase: the surface and both ring bands come back to where they
started, so frames 0 .. N-1 with phase = 0.4 + 2*pi*i/N loop without a seam.
"""
import math, os, re
from xml.sax.saxutils import escape

FONT = "JetBrains Mono"
CW = 0.6  # JetBrains Mono advance width, in em
START = 0.4  # phase of the still wallpaper; the animation starts here so stopping it doesn't jump

# planet ocean / continents per theme, as palette keys (so the red planet stays red)
PLANET = {"orbit": ("COOL", "ACCENT2"), "expedition": ("COOL", "ACCENT"), "red-planet": ("STRIPE4", "ACCENT2"),
          "nebula": ("ACCENT", "WARN"), "aurora": ("COOL", "ACCENT"), "earthrise": ("ACCENT", "ACCENT2"),
          "solar": ("ACCENT2", "ACCENT"), "stardust": ("STRIPE2", "STRIPE4"), "eclipse": ("STRIPE3", "ACCENT")}


def palette(path):
    p = {}
    for line in open(path):
        m = re.match(r'^([A-Z0-9_]+)="?([^"]*)"?', line.strip())
        if m: p[m[1]] = m[2]
    return p


def deep(hexc):  # the theme's darkest shade: background colour at 45 %
    return "#" + "".join(f"{round(int(hexc[i:i + 2], 16) * 0.45):02X}" for i in (1, 3, 5))


def text_rows(rows, x, y, size, line, color, weight=400, spacing=0):
    """ASCII art as SVG text: one <text> per row, spaces kept."""
    out = []
    for i, r in enumerate(rows):
        if r.strip():
            out.append(f'<text x="{x}" y="{y + size + i * line:.1f}" font-family="{FONT}" font-size="{size}" font-weight="{weight}" '
                       f'letter-spacing="{spacing}" fill="{color}" xml:space="preserve">{escape(r)}</text>')
    return "".join(out)


def planet(phase, r):
    """Ringed planet as three ASCII layers (ocean, continents, ring). Same drawing as the canvas mockups."""
    C, R = math.ceil(r * 4.4), math.ceil(r * 2.06)
    cx, cy, asp, t, ramp = C / 2, R / 2, 0.55, -0.32, " .:-=+*#%@"
    L = (-0.55, -0.5, 0.67)
    sea, land, ring = [], [], []
    for y in range(R):
        a1 = a2 = a3 = ""
        for x in range(C):
            u, v = (x - cx) / r, (y - cy) / (r * asp)
            ru, rv = u * math.cos(t) + v * math.sin(t), -u * math.sin(t) + v * math.cos(t)
            rr = math.hypot(ru, rv / 0.26)
            in_ring = 1.3 < rr < 1.95 and not (1.6 < rr < 1.67)
            d = u * u + v * v
            c1 = c2 = c3 = " "
            if in_ring and (rv > 0 or d >= 1):  # front half of the ring crosses the planet
                a = math.atan2(rv / 0.26, ru) - phase * (2 if rr < 1.6 else 1)  # whole-number speeds: loops every turn
                g = math.sin(a * 14 + rr * 9) + 0.6 * math.sin(a * 5 - rr * 4)
                c3 = "%" if g > 0.9 else ("=" if rr < 1.6 else "-") if g > -0.1 else ("-" if rr < 1.6 else ".")
            elif d < 1:
                z = math.sqrt(1 - d)
                sh = max(0.0, u * L[0] + v * L[1] + z * L[2])
                lon, lat = math.atan2(u, z) + phase, math.asin(max(-1.0, min(1.0, v)))
                f = (math.sin(3 * lon + 1.5 * math.sin(2 * lat)) * math.cos(1.5 * lat)
                     + 0.5 * math.sin(7 * lon + 3 * lat + 1.3) + 0.25 * math.sin(13 * lon - 5 * lat + 0.7))
                lvl = 1 + math.floor(sh * 9)
                if f > 0.45: c2 = ramp[max(2, min(9, lvl + 1))]   # continents
                else: c1 = ramp[max(1, min(6, lvl - 1))]          # ocean, lighter so land stands out
            a1 += c1; a2 += c2; a3 += c3
        sea.append(a1.rstrip()); land.append(a2.rstrip()); ring.append(a3.rstrip())
    return sea, land, ring, C, R


def planet_svg(p, key, x, y, size, line, r, layers=("sea", "land", "ring"), phase=START):
    sea, land, ring, C, R = planet(phase, r)
    sc, lc = (p[k] for k in PLANET.get(key, PLANET["orbit"]))
    parts = {"sea": text_rows(sea, x, y, size, line, sc), "land": text_rows(land, x, y, size, line, lc),
             "ring": text_rows(ring, x, y, size, line, p["FG"])}
    return "".join(parts[k] for k in layers), C * size * CW, R * line



def wallpaper_svg(p, key, phase=START, w=1920, h=1080, bg=True):
    body, pw, ph = planet_svg(p, key, 0, 0, 11, 12, 34, phase=phase)
    rect = f'<rect width="{w}" height="{h}" fill="{deep(p["BG"])}"/>' if bg else ""
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}">{rect}'
            f'<g transform="translate({(w - pw) / 2:.0f} {(h - ph) / 2:.0f})">{body}</g></svg>')
