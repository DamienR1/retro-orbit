"""Frames for the retro design's animated wallpaper: one full turn of the ASCII planet.

    python3 ascii_planet_loop.py <palette file> <theme> <out dir> [frames]

Writes <out dir>/0000.png … as 1920x1080 PNGs (needs rsvg-convert); live-wallpaper.sh makes the loop video.
"""
import math, os, subprocess, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import ascii_planet as ap  # noqa: E402

pal_path, key, out = sys.argv[1:4]
n = int(sys.argv[4]) if len(sys.argv) > 4 else 160
p = ap.palette(pal_path)
os.makedirs(out, exist_ok=True)
for i in range(n):
    svg = ap.wallpaper_svg(p, key, phase=ap.START + 2 * math.pi * i / n)
    subprocess.run(["rsvg-convert", "-w", "1920", "-h", "1080", "-o", os.path.join(out, f"{i:04d}.png")],
                   input=svg.encode(), check=True)
