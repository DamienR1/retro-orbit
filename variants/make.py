"""Build a badge variant of every asset that shows the mission badge (wallpapers and everything
made from them: logout, boot menu, drifting-star layer; plus the boot splash badge and the
early-boot logo).

    python3 variants/make.py          → variants/orbit/ (same layout as the repo; copy it over the repo to rebuild)
"""
import os, subprocess, sys
from PIL import Image, ImageEnhance

badge = sys.argv[1] if len(sys.argv) > 1 else "ORBIT"
os.environ["RETRO_BADGE"] = badge
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(HERE)
OUT = os.path.join(HERE, badge.lower())
sys.path.insert(0, os.path.join(ROOT, "wallpapers"))
import generate as wall  # noqa: E402  (reads RETRO_BADGE)
sys.path.insert(0, os.path.join(ROOT, "boot"))
import importlib.util  # noqa: E402
spec = importlib.util.spec_from_file_location("bootgen", os.path.join(ROOT, "boot", "generate.py"))
boot = importlib.util.module_from_spec(spec); spec.loader.exec_module(boot)


def png(svg, path, w, h=None):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    args = ["rsvg-convert", "-w", str(w)] + (["-h", str(h)] if h else []) + ["-o", path]
    subprocess.run(args, input=svg.encode(), check=True)


for key, t in wall.THEMES.items():
    FILE = boot.FILES[key]
    wp = os.path.join(OUT, "wallpapers", f"{key}.png")
    png(wall.build(key), wp, 1920, 1080)                                         # wallpaper
    png(wall.build(key, "fg"), os.path.join(OUT, "wallpapers", "live", key, "fg.png"), 1920, 1080)  # star layer
    img = Image.open(wp).convert("RGB")
    d = os.path.join(OUT, "wlogout", FILE); os.makedirs(d, exist_ok=True)
    ImageEnhance.Brightness(img).enhance(0.68).save(os.path.join(d, "bg.png"), optimize=True)  # logout
    d = os.path.join(OUT, "boot", "grub", FILE); os.makedirs(d, exist_ok=True)
    ImageEnhance.Brightness(img).enhance(0.62).save(os.path.join(d, "background.png"), optimize=True)  # boot menu
    s = t["stripes"]                                                              # boot splash badge
    svg = f"""<svg xmlns="http://www.w3.org/2000/svg" width="300" height="300" viewBox="0 0 300 300">
<defs><clipPath id="c"><circle cx="150" cy="150" r="128"/></clipPath></defs>
<circle cx="150" cy="150" r="146" fill="{t['ring']}"/>
<circle cx="150" cy="150" r="128" fill="{t['badge']}"/>
<g clip-path="url(#c)"><circle cx="150" cy="350" r="134" fill="{s[1]}"/><circle cx="150" cy="350" r="118" fill="{s[2]}"/><circle cx="150" cy="350" r="102" fill="{s[3]}"/></g>
<path d="M150 58 l9 22 l22 9 l-22 9 l-9 22 l-9 -22 l-22 -9 l22 -9 Z" fill="{t['ink']}"/>
<text x="150" y="176" text-anchor="middle" font-family="DejaVu Sans" font-weight="bold" font-size="{56 if len(badge) <= 3 else 48}" letter-spacing="4" fill="{t['ink']}">{badge}</text>
</svg>"""
    d = os.path.join(OUT, "boot", "plymouth", FILE)
    png(svg, os.path.join(d, "badge.png"), 300, 300)
    b = Image.open(os.path.join(d, "badge.png")).convert("RGBA")                  # early-boot logo
    sp = Image.new("RGB", b.size, (0, 0, 0)); sp.paste(b, (0, 0), b); sp.save(os.path.join(d, "splash.bmp"), "BMP")
    print("built", badge, key)
