"""Retro Orbit backgrounds for the Homarr dashboard (widgets cover the middle, so the
interest sits at the edges): calm starfield + contours, stripes sweeping up from the
bottom-left so they peek through the gaps between cards, MK3 badge in the bottom-right.
    python3 homarr_bg.py ../extras/homarr     → homarr-<theme>.jpg (2560×1440) for each theme
"""
import re, subprocess, sys
import generate as g

LABEL = "MK"   # placeholder; the badge text is drawn as two stacked lines below
W, H = g.W, g.H  # 1920×1080 design space, rendered at 2560 wide


def small_star(svg, cx, cy, ink):
    """The full-size badge's star is too big for the small badge — redraw it smaller and lower."""
    star = (f'<path d="M {cx} {cy - 58} l 5.4 13.5 l 13.5 5.4 l -13.5 5.4 l -5.4 13.5 l -5.4 -13.5 '
            f'l -13.5 -5.4 l 13.5 -5.4 Z" fill="{ink}"/>')
    return re.sub(r'<path d="M [^"]*l 7 18[^"]*"[^>]*/>', star, svg, count=1)


def band(cols, x0, y0, x1, y1, thick=30):
    """Straight parallel stripes from (x0,y0) to (x1,y1), first color on top."""
    out = []
    for i, c in enumerate(cols):
        a, b = i * thick, (i + 1) * thick + 0.6
        out.append(f'<polygon fill="{c}" points="{x0},{y0 + a} {x1},{y1 + a} {x1},{y1 + b} {x0},{y0 + b}"/>')
    return "".join(out)


def build(name):
    t = g.THEMES[name]
    sky = g.build(name, "bg")                       # sky, nebula glow, contour lines
    sky = sky[sky.index(">") + 1: sky.rindex("</svg>")]
    stars = [s for s in g.star_list(t)]
    dim = [(x, y, r, op * 0.75) for x, y, r, op in stars[::2]]   # sparser, softer
    s = t["stripes"]
    badge = g.badge_svg(dict(t, name=LABEL), cx=1770, cy=930, r=78)
    # two stacked lines: big "MK", smaller "CLUSTER" underneath
    cx, cy = 1770, 930
    lines = (f'<text x="{cx}" y="{cy - 1}" text-anchor="middle" font-family="DejaVu Sans" font-weight="bold" '
             f'font-size="27" letter-spacing="4" fill="{t["ink"]}">MK</text>'
             f'<text x="{cx}" y="{cy + 20}" text-anchor="middle" font-family="DejaVu Sans" font-weight="bold" '
             f'font-size="13" letter-spacing="3" fill="{t["ink"]}">CLUSTER</text>')
    badge = re.sub(r'<text[^>]*>[^<]*</text>', lines, badge, count=1)
    badge = small_star(badge, cx, cy, t["ink"])
    return f"""<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">
{sky}
{g.star_svg(dim)}
{band(s, -80, 1010, W + 80, 560)}
{badge}
</svg>"""


if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else "."
    for n in g.THEMES:
        svg = build(n)
        png = subprocess.run(["rsvg-convert", "-w", "2560", "-h", "1440"],
                             input=svg.encode(), check=True, capture_output=True).stdout
        from io import BytesIO
        from PIL import Image
        Image.open(BytesIO(png)).convert("RGB").save(f"{out}/homarr-{n}.jpg", quality=90)
        print("wrote", n)
