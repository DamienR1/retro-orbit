#!/usr/bin/env python3
"""Retro Orbit: a theme palette from a wallpaper (retro-theme --from-wallpaper).

  wallcolors.py <image> <out.palette> [themes dir]

Shrinks the image with ImageMagick, groups its pixels into 8 colors (k-means), then maps them onto the
palette roles the built-in themes use: a dark background in the image's own hue, a light "cream", the most
colorful hue as the accent, a second hue, a cool color, a warning red and four wallpaper stripes.
The themes dir (optional) is used to borrow the cursor and folder icons of the closest built-in theme.
Standard library plus the `magick` command only.
"""
import colorsys
import re
import subprocess
import sys
from pathlib import Path


def pixels(path):
    raw = subprocess.run(["magick", f"{path}[0]", "-resize", "96x96!", "-colorspace", "sRGB", "-depth", "8", "rgb:-"],
                         capture_output=True, check=True).stdout
    return [tuple(raw[i:i + 3]) for i in range(0, len(raw) - 2, 3)]


def kmeans(px, k=8, rounds=12):
    srt = sorted(px, key=lambda p: sum(p))
    cent = [srt[int((i + 0.5) * len(srt) / k)] for i in range(k)]
    groups = []
    for _ in range(rounds):
        groups = [[] for _ in cent]
        for p in px:
            j = min(range(len(cent)), key=lambda c: sum((p[i] - cent[c][i]) ** 2 for i in range(3)))
            groups[j].append(p)
        cent = [tuple(sum(c[i] for c in g) / len(g) for i in range(3)) if g else cent[n] for n, g in enumerate(groups)]
    return [(cent[n], len(g)) for n, g in enumerate(groups) if g]


def hls(rgb):
    return colorsys.rgb_to_hls(*(c / 255 for c in rgb))


def hexc(h, l, s):
    r, g, b = colorsys.hls_to_rgb(h % 1.0, max(0, min(1, l)), max(0, min(1, s)))
    return "#%02X%02X%02X" % (round(r * 255), round(g * 255), round(b * 255))


def lum(hx):
    def ch(v):
        v /= 255
        return v / 12.92 if v <= 0.03928 else ((v + 0.055) / 1.055) ** 2.4
    r, g, b = (int(hx[i:i + 2], 16) for i in (1, 3, 5))
    return 0.2126 * ch(r) + 0.7152 * ch(g) + 0.0722 * ch(b)


def contrast(a, b):
    la, lb = sorted((lum(a), lum(b)), reverse=True)
    return (la + 0.05) / (lb + 0.05)


def hue_dist(a, b):
    d = abs(a - b) % 1.0
    return min(d, 1 - d)


def main():
    img, out = sys.argv[1], Path(sys.argv[2])
    themes = Path(sys.argv[3]) if len(sys.argv) > 3 else None
    cl = [(hls(c), n) for c, n in kmeans(pixels(img))]
    total = sum(n for _, n in cl)

    # background: the darkest color that covers a real part of the image, in its own hue
    big = [c for c in cl if c[1] >= total * 0.04] or cl
    (bh, _, bs), _ = min(big, key=lambda c: c[0][1])
    bs = min(bs, 0.45)
    BG, BG2, MUTED = hexc(bh, 0.13, bs), hexc(bh, 0.19, bs), hexc(bh, 0.36, min(bs + 0.05, 0.35))
    # foreground: a light "cream" in the hue of the lightest color
    (fh, _, fs), _ = max(big, key=lambda c: c[0][1])
    FG = hexc(fh, 0.88, min(fs, 0.35))

    # accent: the most colorful hue (weighted by how much of the image has it)
    vivid = sorted((c for c in cl if c[0][2] >= 0.2 and 0.2 <= c[0][1] <= 0.85),
                   key=lambda c: c[1] * c[0][2], reverse=True)
    ah = vivid[0][0][0] if vivid else (bh + 0.5)
    as_ = max(vivid[0][0][2], 0.6) if vivid else 0.6
    ACCENT = hexc(ah, 0.56, as_)
    second = next((c for c in vivid[1:] if hue_dist(c[0][0], ah) >= 0.08), None)
    h2 = second[0][0] if second else ah + 0.1
    ACCENT2 = hexc(h2, 0.62, max(second[0][2], 0.55) if second else 0.6)
    cool = next((c for c in vivid if 0.45 <= c[0][0] <= 0.7), None)
    COOL = hexc(cool[0][0] if cool else 0.56, 0.62, 0.42)
    WARN = hexc(0.02 if hue_dist(ah, 0.02) > 0.04 else 0.97, 0.48, 0.62)   # a red that isn't the accent
    ON_ACCENT = BG if contrast(ACCENT, BG) >= contrast(ACCENT, FG) else FG

    # closest built-in theme by accent color: its cursor and folder icons
    extras = "Retro-Orbit"
    if themes and themes.is_dir():
        best = None
        for f in themes.glob("*.palette"):
            if f.stem == "custom":
                continue
            t = f.read_text()
            a = re.search(r'^ACCENT="(#[0-9A-Fa-f]{6})"', t, re.M)
            fl = re.search(r'^FILE="([^"]+)"', t, re.M)
            if a and fl:
                d = sum((int(a.group(1)[i:i + 2], 16) - int(ACCENT[i:i + 2], 16)) ** 2 for i in (1, 3, 5))
                if best is None or d < best[0]:
                    best = (d, fl.group(1))
        if best:
            extras = best[1]

    roles = {
        "LABEL": "Custom · colors from your wallpaper", "FILE": "Custom", "MISSION": "custom", "EXTRAS_FILE": extras,
        "BG": BG, "BG2": BG2, "FG": FG, "ACCENT": ACCENT, "ON_ACCENT": ON_ACCENT, "ACCENT2": ACCENT2, "WARN": WARN,
        "COOL": COOL, "MUTED": MUTED, "BAR_BORDER": FG, "LAUNCHER_BG": FG, "LAUNCHER_FG": BG, "INPUT_BG": BG,
        "BAR_BG": FG, "BAR_FG": BG, "BAR_OUTLINE": BG, "BAR_ACTIVE": ACCENT, "BAR_ACTIVE_FG": ON_ACCENT, "BAR_DOT": BG2,
        "BAR_PILL": ACCENT2, "BAR_PILL_FG": BG,
        "STRIPE1": COOL, "STRIPE2": ACCENT2, "STRIPE3": ACCENT, "STRIPE4": WARN,
        "MENU_SEL": ACCENT, "MENU_SEL_FG": ON_ACCENT, "APP_SEL": ACCENT, "APP_SEL_FG": ON_ACCENT,
    }
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text("# Custom — colors taken from your wallpaper (retro-theme --from-wallpaper)\n"
                   + "".join(f'{k}="{v}"\n' for k, v in roles.items()))


def selftest():
    assert hue_dist(0.95, 0.05) < 0.11
    assert contrast("#000000", "#FFFFFF") > 20
    assert hexc(0, 0.5, 1) == "#FF0000"


if __name__ == "__main__":
    selftest()
    if len(sys.argv) < 3:
        sys.exit(__doc__)
    main()
