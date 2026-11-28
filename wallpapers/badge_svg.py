"""Standalone MK / CLUSTER mission badge for each theme (text converted to outlines).
    python3 badge_svg.py ../extras/badges   → badge-<theme>.svg
"""
import re, sys
from fontTools.ttLib import TTFont
from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.transformPen import TransformPen
import generate as g

FONT = TTFont("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf")
GS, CMAP, UPM = FONT.getGlyphSet(), FONT.getBestCmap(), FONT["head"].unitsPerEm


def small_star(svg, cx, cy, ink):
    """The full-size badge's star is too big for the small badge — redraw it smaller and lower."""
    star = (f'<path d="M {cx} {cy - 58} l 5.4 13.5 l 13.5 5.4 l -13.5 5.4 l -5.4 13.5 l -5.4 -13.5 '
            f'l -13.5 -5.4 l 13.5 -5.4 Z" fill="{ink}"/>')
    return re.sub(r'<path d="M [^"]*l 7 18[^"]*"[^>]*/>', star, svg, count=1)


def text_path(txt, cx, baseline, size, spacing, fill):
    """Centered text as one SVG path (DejaVu Sans Bold outlines)."""
    sc = size / UPM
    adv = [GS[CMAP[ord(c)]].width * sc for c in txt]
    width = sum(adv) + spacing * (len(txt) - 1)
    x = cx - width / 2
    pen = SVGPathPen(GS)
    for c, a in zip(txt, adv):
        GS[CMAP[ord(c)]].draw(TransformPen(pen, (sc, 0, 0, -sc, x, baseline)))
        x += a + spacing
    return f'<path fill="{fill}" d="{pen.getCommands()}"/>'


def badge(name, size=220):
    t = g.THEMES[name]
    cx = cy = size / 2
    r = 78
    svg = g.badge_svg(t, cx=cx, cy=cy, r=r)
    lines = (text_path("MK", cx, cy - 1, 27, 4, t["ink"]) +
             text_path("CLUSTER", cx, cy + 20, 13, 3, t["ink"]))
    svg = re.sub(r'<text[^>]*>[^<]*</text>', lines, svg, count=1)
    svg = small_star(svg, cx, cy, t["ink"])
    svg = svg.replace('id="bclip"', f'id="bclip-{name}"').replace('url(#bclip)', f'url(#bclip-{name})')
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{size}" height="{size}" '
            f'viewBox="0 0 {size} {size}">{svg}</svg>\n')


if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else "."
    for n in g.THEMES:
        open(f"{out}/badge-{n}.svg", "w").write(badge(n))
        print("wrote", n)
