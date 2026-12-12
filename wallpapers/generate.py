"""Retro Orbit wallpapers: starfield + topo contours + sweeping stripes + ORBIT badge.
Regenerate:  python3 generate.py . && for n in orbit expedition red-planet; do rsvg-convert -w 1920 -h 1080 $n.svg -o $n.png; done
"""
import sys
import numpy as np
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

W, H = 1920, 1080
BADGE = __import__("os").environ.get("RETRO_BADGE", "ORBIT")   # text on the mission badge

THEMES = {
    "orbit": dict(
        bg="#101D33", neb=["#2B4F7E", "#1F3D66", "#35577F"],
        stripes=["#6FA8C7", "#E9B44C", "#E8742C", "#C8452C"],
        badge="#1B2E4B", ring="#F3E6C8", ink="#F3E6C8", name=BADGE, seed=7),
    "expedition": dict(
        bg="#17306A", neb=["#3A63B8", "#2B4F9E", "#4A72C4"],
        stripes=["#F1EADB", "#F2B33D", "#EE7D2B", "#D9452E"],
        badge="#2B4F9E", ring="#F1EADB", ink="#F1EADB", name=BADGE, seed=11),
    "red-planet": dict(
        bg="#121731", neb=["#4A2236", "#2A2F5A", "#5A2A2E"],
        stripes=["#F2E3C6", "#E0562F", "#D9412B", "#9E2A22"],
        badge="#1A2140", ring="#F2E3C6", ink="#F2E3C6", name=BADGE, seed=23),
    "nebula": dict(
        bg="#150E2A", neb=["#4B2A7A", "#2E2160", "#6A2E6E"],
        stripes=["#8FA8F0", "#F2A65A", "#E0567A", "#B57BE0"],
        badge="#2A1F4D", ring="#F1E6F7", ink="#F1E6F7", name=BADGE, seed=31),
    "aurora": dict(
        bg="#0B1D1A", neb=["#1F4F45", "#163D36", "#2B5E3E"],
        stripes=["#7FCFC0", "#D9C85A", "#5CC08A", "#2E7D5B"],
        badge="#183A33", ring="#EAF2DC", ink="#EAF2DC", name=BADGE, seed=37),
    "earthrise": dict(
        bg="#0A1A33", neb=["#1E4A7A", "#163A5E", "#1F5A4A"],
        stripes=["#8FD3E8", "#4FB0DE", "#6CBF6A", "#3F8F4F"],
        badge="#17335A", ring="#EEF3E6", ink="#EEF3E6", name=BADGE, seed=41),
    "solar": dict(
        bg="#16120A", neb=["#4A3A12", "#3A2E10", "#5A3E14"],
        stripes=["#FFF1C4", "#F2C230", "#E8892B", "#B8561E"],
        badge="#2B2416", ring="#F5CE45", ink="#F7EED3", name=BADGE, seed=43),
    "stardust": dict(
        bg="#170F1E", neb=["#5A2350", "#3A1F4A", "#6E2A55"],
        stripes=["#FFD1E3", "#FF9EC4", "#FF6FA8", "#C2407A"],
        badge="#2E1D38", ring="#FFD1E3", ink="#FCE6EF", name=BADGE, seed=47),
    "eclipse": dict(
        bg="#0E0E0E", neb=["#2E2E2E", "#242424", "#3A3A3A"],
        stripes=["#FFFFFF", "#BFBFBF", "#7F7F7F", "#4A4A4A"],
        badge="#1F1F1F", ring="#E6E6E6", ink="#EDEDED", name=BADGE, seed=53),
}


def contours(seed):
    rng = np.random.default_rng(seed)
    gx, gy = np.meshgrid(np.linspace(0, W, 240), np.linspace(0, H, 135))
    z = np.zeros_like(gx)
    for _ in range(22):
        cx, cy = rng.uniform(-200, W + 200), rng.uniform(-200, H + 200)
        s = rng.uniform(160, 520)
        z += rng.uniform(-1, 1) * np.exp(-((gx - cx) ** 2 + (gy - cy) ** 2) / (2 * s * s))
    fig = plt.figure()
    cs = plt.contour(gx, gy, z, levels=26)
    paths = []
    for segs in cs.allsegs:
        for seg in segs:
            if len(seg) < 6:
                continue
            pts = " ".join(f"{x:.1f},{y:.1f}" for x, y in seg[::2])
            paths.append(pts)
    plt.close(fig)
    return paths


def stripes_svg(cols, top=270, thick=26):
    """Stripes as exact parallel offsets of one curve, so no gaps open on the bend."""
    y0 = top + thick * len(cols) / 2          # centerline of the whole band
    drop, bend = 310, 360
    t = np.linspace(0, 1, 400)
    p0, p1, p2, p3 = (np.array(p, float) for p in [(-60, y0 + drop), (bend * 0.25, y0 + drop * 0.35),
                                                   (bend * 0.55, y0), (bend, y0)])
    curve = ((1 - t)[:, None] ** 3 * p0 + 3 * ((1 - t) ** 2 * t)[:, None] * p1
             + 3 * ((1 - t) * t ** 2)[:, None] * p2 + (t ** 3)[:, None] * p3)
    line = np.column_stack([np.linspace(bend, W + 60, 50), np.full(50, y0)])
    pts = np.vstack([curve, line[1:]])
    d = np.gradient(pts, axis=0)
    n = np.column_stack([d[:, 1], -d[:, 0]]) / np.linalg.norm(d, axis=1)[:, None]
    if n[-1, 1] > 0:
        n = -n                                   # make the normal point up
    out = []
    half = thick * len(cols) / 2
    for i, c in enumerate(cols):
        a = pts + n * (half - i * thick + 0.5)          # upper edge (slight overlap)
        b = pts + n * (half - (i + 1) * thick - 0.5)    # lower edge
        poly = np.vstack([a, b[::-1]])
        out.append(f'<polygon fill="{c}" points="' + " ".join(f"{x:.1f},{y:.1f}" for x, y in poly) + '"/>')
    return "\n".join(out)


def badge_svg(t, cx=1490, cy=322, r=118):
    s = t["stripes"]
    arcs = "".join(
        f'<circle cx="{cx}" cy="{cy + r * 1.55:.1f}" r="{r * (1.05 - k * 0.13):.1f}" fill="{c}"/>'
        for k, c in enumerate([s[1], s[2], s[3]]))
    star = (f'<path d="M {cx} {cy - 78} l 7 18 l 18 7 l -18 7 l -7 18 l -7 -18 l -18 -7 l 18 -7 Z" '
            f'fill="{t["ink"]}"/>')
    dots = "".join(f'<circle cx="{cx + dx}" cy="{cy + 36}" r="2.6" fill="{t["ink"]}"/>' for dx in (-48, -24, 0, 24, 48))
    fs = 44 if len(t["name"]) <= 4 else (40 if len(t["name"]) <= 5 else (26 if len(t["name"]) <= 8 else 20))
    return f"""
<clipPath id="bclip"><circle cx="{cx}" cy="{cy}" r="{r}"/></clipPath>
<circle cx="{cx}" cy="{cy}" r="{r + 14}" fill="{t['ring']}"/>
<circle cx="{cx}" cy="{cy}" r="{r}" fill="{t['badge']}"/>
<g clip-path="url(#bclip)">{arcs}</g>
{star}
<text x="{cx}" y="{cy + 14}" text-anchor="middle" font-family="DejaVu Sans" font-weight="bold"
      font-size="{fs}" letter-spacing="5" fill="{t['ink']}">{t['name']}</text>
{dots}"""


def star_list(t):
    rng = np.random.default_rng(t["seed"] + 100)
    out = []
    for _ in range(170):
        x, y = rng.uniform(0, W), rng.uniform(0, H)
        rr = rng.choice([1.1, 1.4, 1.8, 2.4, 3.4], p=[0.35, 0.3, 0.2, 0.1, 0.05])
        op = rng.uniform(0.55, 1)
        out.append((x, y, rr, op))
    return out


def star_svg(stars, dx=0):
    return "".join(f'<circle cx="{x + dx:.0f}" cy="{y:.0f}" r="{rr}" fill="#FFFFFF" opacity="{op:.2f}"/>'
                   for x, y, rr, op in stars)


def build(name, layer="all"):
    """layer: all | bg (sky, nebula, contours) | far / near (star tiles, 2W wide) | fg (stripes + badge)."""
    t = THEMES[name]
    head = f'<svg xmlns="http://www.w3.org/2000/svg" width="{{w}}" height="{H}" viewBox="0 0 {{w}} {H}">'
    stars = star_list(t)
    if layer in ("far", "near"):
        pick = [s for s in stars if (s[2] <= 1.4) == (layer == "far")]
        # drawn three times so a 2W-wide tile scrolled by 0..W always wraps seamlessly
        return head.format(w=2 * W) + "".join(star_svg(pick, dx) for dx in (-W, 0, W, 2 * W)) + "</svg>"
    fg = f"{stripes_svg(t['stripes'])}\n{badge_svg(t)}"
    if layer == "fg":
        return head.format(w=W) + fg + "</svg>"
    neb = "".join(
        f'<radialGradient id="n{i}"><stop offset="0" stop-color="{c}" stop-opacity="0.55"/>'
        f'<stop offset="1" stop-color="{c}" stop-opacity="0"/></radialGradient>'
        for i, c in enumerate(t["neb"]))
    blobs = "".join(
        f'<ellipse cx="{x}" cy="{y}" rx="{rx}" ry="{ry}" fill="url(#n{i})"/>'
        for i, (x, y, rx, ry) in enumerate([(1250, 700, 760, 420), (420, 560, 620, 380), (1560, 300, 520, 300)]))
    topo = "".join(f'<polyline points="{p}"/>' for p in contours(t["seed"]))
    sky = (f"<defs>{neb}</defs>\n<rect width=\"{W}\" height=\"{H}\" fill=\"{t['bg']}\"/>\n{blobs}\n"
           f"<g fill=\"none\" stroke=\"{t['ink']}\" stroke-opacity=\"0.16\" stroke-width=\"1.3\">{topo}</g>")
    if layer == "bg":
        return head.format(w=W) + sky + "</svg>"
    return head.format(w=W) + f"\n{sky}\n{star_svg(stars)}\n{fg}\n</svg>"


if __name__ == "__main__":
    out = sys.argv[1]
    for n in THEMES:
        open(f"{out}/{n}.svg", "w").write(build(n))
        print("wrote", n)
