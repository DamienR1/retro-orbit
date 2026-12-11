"""Build the "retro" design: the btop / ASCII-art look, as an overlay on the new age files.

    python3 variants/make_retro.py        → variants/retro/      (MK3 badge, every file)
    python3 variants/make_retro.py MK2    → variants/retro-mk2/  (only the files that carry the badge)

install.sh copies variants/retro/ over the installed files when the design is "retro"
(retro-theme --design retro), then variants/retro-<badge>/ when that exists.
Needs rsvg-convert and ImageMagick (magick). Output is committed, so installs need neither.
"""
import math, os, random, re, shutil, subprocess, sys
from xml.sax.saxutils import escape

BADGE = (sys.argv[1] if len(sys.argv) > 1 else "MK3").upper()
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(HERE)
OUT = os.path.join(HERE, "retro" if BADGE == "MK3" else "retro-" + BADGE.lower())
FONT = "JetBrains Mono"
CW = 0.6  # JetBrains Mono advance width, in em

# planet ocean / continents per theme, as palette keys (so the red planet stays red)
PLANET = {"orbit": ("COOL", "ACCENT2"), "expedition": ("COOL", "ACCENT"), "red-planet": ("STRIPE4", "ACCENT2"),
          "nebula": ("ACCENT", "WARN"), "aurora": ("COOL", "ACCENT"), "earthrise": ("ACCENT", "ACCENT2"),
          "solar": ("ACCENT2", "ACCENT"), "stardust": ("STRIPE2", "STRIPE4"), "eclipse": ("STRIPE3", "ACCENT")}

LOGO = r""" ___ ___ _____ ___  ___     ___  ___ ___ ___ _____
| _ \ __|_   _| _ \/ _ \   / _ \| _ \ _ )_ _|_   _|
|   / _|  | | |   / (_) | | (_) |   / _ \| |  | |
|_|_\___| |_| |_|_\\___/   \___/|_|_\___/___| |_|""".split("\n")

# the original mission badge's 4-point star (extras/badges/badge-*.svg), box 37.8 x 37.8
STAR = "M 110 52 l 5.4 13.5 l 13.5 5.4 l -13.5 5.4 l -5.4 13.5 l -5.4 -13.5 l -13.5 -5.4 l 13.5 -5.4 Z"

# 16x16 pixel art. Power icons: x = line, a = accent. Folder: o outline, h highlight, b body, s shade
PIX = {
    'lock': ['................', '.....xxxxxx.....', '....xx....xx....', '...xx......xx...', '...x........x...', '...x........x...', '..xxxxxxxxxxxx..', '..xaaaaaaaaaax..', '..xaaaaaaaaaax..', '..xaaaaxxaaaax..', '..xaaaaxxaaaax..', '..xaaaaaxaaaax..', '..xaaaaaaaaaax..', '..xxxxxxxxxxxx..', '................', '................'],
    'logout': ['................', '.xxxxxxx........', '.xaaaaax........', '.xaaaaax........', '.xaaaaax....x...', '.xaaaaax....xx..', '.xaaaxxxxxxxxxx.', '.xaaaxxxxxxxxxxx', '.xaaaxxxxxxxxxx.', '.xaaaaax....xx..', '.xaaaaax....x...', '.xaaaaax........', '.xaaaaax........', '.xxxxxxx........', '................', '................'],
    'suspend': ['................', '...........aaaa.', '.............a..', '.....xx.....a...', '...xxa.....aaaa.', '..xaaa..........', '..xaaa..........', '.xaaaa..........', '.xaaaa..........', '.xaaaaa.........', '.xaaaaaa........', '..xaaaaaaaax....', '..xaaaaaaaax....', '...xxaaaaxx.....', '.....xxxx.......', '................'],
    'hibernate': ['................', '................', '.......xx.......', '.......xx.......', '..x....xx....x..', '..xx...xx...xx..', '...xxx.xx.xxx...', '.....xxxxxx.....', '......xxxx......', '.....xxxxxx.....', '...xxx.xx.xxx...', '..xx...xx...xx..', '..x....xx....x..', '.......xx.......', '.......xx.......', '................'],
    'reboot': ['................', '........aa......', '.....xxxaaa.....', '....xxxxaaaa....', '...xx...aaa.....', '..xx....aa..xx..', '..x..........x..', '.xx..........xx.', '.xx..........xx.', '.xx..........xx.', '..x..........x..', '..xx........xx..', '...xx......xx...', '....xxxxxxxx....', '.....xxxxxx.....', '................'],
    'shutdown': ['................', '.......xx.......', '.......xx.......', '...x...xx...x...', '..xxx..xx..xxx..', '..xx...xx...xx..', '.xx....xx....xx.', '.xx....xx....xx.', '.xx....xx....xx.', '.xx..........xx.', '.xx..........xx.', '..xx........xx..', '..xxx......xxx..', '...xxxx..xxxx...', '.....xxxxxx.....', '................'],
}
FOLDER = ['................', '.ooooo..........', 'ohhhhho.........', 'ohbbbbbooooooooo', 'ohhhhhhhhhhhhhbo', 'ohbbbbbbbbbbbbso', 'ohbbbbbbbbbbbbso', 'ohbbbbbbbbbbbbso', 'ohbbbbbbbbbbbbso', 'ohbbbbbbbbbbbbso', 'ohbbbbbbbbbbbbso', 'ohbbbbbbbbbbbbso', 'ohbbbbbbbbbbbbso', 'ohssssssssssssso', '.ooooooooooooooo', '................']
EMBLEM = {
    'down': ['..e..', '..e..', '..e..', 'eeeee', '.eee.', '..e..'],
    'note': ['..eee', '..e.e', '..e..', '..e..', 'eee..', 'eee..'],
    'home': ['..e..', '.eee.', 'eeeee', '.e.e.', '.e.e.', '.eee.'],
    'doc': ['eeeee', '.....', 'eeeee', '.....', 'eeee.', '.....'],
    'image': ['eeeee', 'e...e', 'e..ee', 'e.eee', 'eeeee', '.....'],
    'play': ['e....', 'ee...', 'eee..', 'eeee.', 'eee..', 'ee...'],
    'net': ['.e...', 'eeeee', '.e...', '...e.', 'eeeee', '...e.'],
    'plus': ['.....', '..e..', '..e..', 'eeeee', '..e..', '..e..'],
    'screen': ['eeeee', 'e...e', 'e...e', 'eeeee', '..e..', '.eee.'],
    'globe': ['.eee.', 'e.e.e', 'eeeee', 'e.e.e', '.eee.', '.....'],
    'tpl': ['ee.ee', 'e...e', 'e...e', 'e...e', 'ee.ee', '.....'],
    'text': ['.eee.', 'e...e', 'eeeee', 'e...e', 'e...e', '.....'],
    'arrow': ['..e..', '...e.', 'eeeee', '...e.', '..e..', '.....'],
}


KEYS = {"lock": "L", "logout": "E", "suspend": "U", "hibernate": "H", "reboot": "R", "shutdown": "S"}  # wlogout/*/layout keybinds


def palette(key):
    p = {}
    for line in open(os.path.join(ROOT, "themes", key + ".palette")):
        m = re.match(r'^([A-Z0-9_]+)="?([^"]*)"?', line.strip())
        if m: p[m[1]] = m[2]
    return p


def deep(hexc):  # the theme's darkest shade: background colour at 45 %
    return "#" + "".join(f"{round(int(hexc[i:i + 2], 16) * 0.45):02X}" for i in (1, 3, 5))


def run(args, data=None):
    subprocess.run(args, input=data, check=True)


def png(svg, path, w, h):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    run(["rsvg-convert", "-w", str(w), "-h", str(h), "-o", path], svg.encode())


def svg(w, h, body, bg=None):
    rect = f'<rect width="{w}" height="{h}" fill="{bg}"/>' if bg else ""
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}">{rect}{body}</svg>'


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
                a = math.atan2(rv / 0.26, ru) - phase * 2.6 / rr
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


def planet_svg(p, key, x, y, size, line, r, layers=("sea", "land", "ring"), phase=0.4):
    sea, land, ring, C, R = planet(phase, r)
    sc, lc = (p[k] for k in PLANET.get(key, PLANET["orbit"]))
    parts = {"sea": text_rows(sea, x, y, size, line, sc), "land": text_rows(land, x, y, size, line, lc),
             "ring": text_rows(ring, x, y, size, line, p["FG"])}
    return "".join(parts[k] for k in layers), C * size * CW, R * line


def star(cx, cy, size, color):
    s = size / 37.8
    return f'<path d="{STAR}" fill="{color}" transform="translate({cx - 110 * s:.2f} {cy - (52 + 18.9) * s:.2f}) scale({s:.4f})"/>'


def badge_svg(p, w, h, bg=None):
    """Star, the badge name and five dots. No circle."""
    k = w / 220
    body = (star(w / 2, 82 * k, 110 * k, p["FG"])
            + f'<text x="{w / 2}" y="{178 * k:.1f}" text-anchor="middle" font-family="{FONT}" font-size="{30 * k:.1f}" font-weight="800" '
              f'letter-spacing="{6 * k:.1f}" fill="{p["FG"]}">{BADGE}</text>'
            + "".join(f'<circle cx="{w / 2 + (i - 2) * 18 * k:.1f}" cy="{200 * k:.1f}" r="{3 * k:.1f}" fill="{p["FG"]}"/>' for i in range(5)))
    return svg(w, h, body, bg)


def pix_path(rows, ch, dx=0, dy=0):
    return "".join(f"M{x + dx} {y + dy}h1v1h-1z" for y, r in enumerate(rows) for x, c in enumerate(r) if c == ch)


def frame(x, y, w, h, color, title="", tcolor=None, size=16, fill="none"):
    """btop-style box: thin square border, title cut into the top edge."""
    out = f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="{fill}" stroke="{color}" stroke-width="2"/>'
    if title:  # a stroke in the box colour behind the title cuts it into the border
        out += (f'<text x="{x + 20}" y="{y + size * 0.35:.1f}" font-family="{FONT}" font-size="{size}" font-weight="700" '
                f'fill="{tcolor or color}" xml:space="preserve" paint-order="stroke" stroke="{fill if fill != "none" else "none"}" '
                f'stroke-width="8">{escape(title)}</text>')
    return out


# ---------------------------------------------------------------- per-theme assets
def wallpaper_body(p, key):
    body, w, h = planet_svg(p, key, 0, 0, 11, 12, 34)
    return f'<g transform="translate({(1920 - w) / 2:.0f} {(1080 - h) / 2:.0f})">{body}</g>'


def build(key):
    p = palette(key); F = p["FILE"]; D = deep(p["BG"])
    pr = lambda *a: os.path.join(OUT, *a)
    badge_only = BADGE != "MK3"
    if not badge_only:
        # wallpaper: ringed planet on the darkest shade
        png(svg(1920, 1080, wallpaper_body(p, key), D), pr("wallpapers", key + ".png"), 1920, 1080)
        # drifting stars: flat bg, two scrolling ASCII star layers, planet on top
        rnd = random.Random(key)
        lay = lambda n, chars, color, size: "".join(
            f'<text x="{rnd.uniform(0, 3840):.0f}" y="{rnd.uniform(20, 1070):.0f}" font-family="{FONT}" font-size="{size}" fill="{color}">{rnd.choice(chars)}</text>'
            for _ in range(n))
        lv = pr("wallpapers", "live", key)
        png(svg(1920, 1080, "", D), os.path.join(lv, "bg.png"), 1920, 1080)
        png(svg(3840, 1080, lay(160, ".·", p["MUTED"], 14)), os.path.join(lv, "far.png"), 3840, 1080)
        png(svg(3840, 1080, lay(70, "+*.", p["FG"], 14)), os.path.join(lv, "near.png"), 3840, 1080)
        png(svg(1920, 1080, wallpaper_body(p, key)), os.path.join(lv, "fg.png"), 1920, 1080)
        # logout: flat darkest shade + btop-box buttons with pixel icons
        wl = pr("wlogout", F)
        png(svg(1920, 1080, "", D), os.path.join(wl, "bg.png"), 1920, 1080)
        for name, ic in PIX.items():
            for hover in (False, True):
                bg, fg, acc, bd = (p["ACCENT"], p["BG"], p["BG"], p["ACCENT"]) if hover else (p["BG"], p["FG"], p["ACCENT"], p["MUTED"])
                body = (frame(6, 18, 288, 330, bd, name, fg, 22, bg)
                        + f'<g transform="translate(78 84) scale(9)" shape-rendering="crispEdges"><path d="{pix_path(ic, "a")}" fill="{acc}"/>'
                          f'<path d="{pix_path(ic, "x")}" fill="{fg}"/></g>'
                        + f'<text x="150" y="300" text-anchor="middle" font-family="{FONT}" font-size="26" font-weight="700" fill="{fg}">[{KEYS[name]}]</text>')
                png(svg(300, 360, body), os.path.join(wl, "icons", name + ("-hover" if hover else "") + ".png"), 300, 360)
        # GRUB: logo + boot box baked into the background; the menu is drawn by GRUB inside the box
        g = pr("boot", "grub", F)
        lw = max(map(len, LOGO)) * 18 * CW
        bgsvg = (text_rows(LOGO, (1920 - lw) / 2, 190, 18, 20, p["ACCENT"], 700)
                 + f'<text x="960" y="330" text-anchor="middle" font-family="{FONT}" font-size="16" letter-spacing="6" fill="{p["COOL"]}">-- MISSION HYPR-1 · BOOT SEQUENCE --</text>'
                 + frame(596, 455, 728, 354, p["MUTED"], "¹boot", p["FG"], 16, D))
        png(svg(1920, 1080, bgsvg, D), os.path.join(g, "background.png"), 1920, 1080)
        cap = lambda w, t, x: svg(w, 40, f'<rect width="{w}" height="40" fill="{p["ACCENT"]}"/>' + (
            f'<text x="{x}" y="27" font-family="{FONT}" font-size="18" font-weight="800" fill="{p["BG"]}">{escape(t)}</text>' if t else ""))
        png(cap(34, "[>", 4), os.path.join(g, "select_w.png"), 34, 40)
        png(cap(8, "", 0), os.path.join(g, "select_c.png"), 8, 40)
        png(cap(22, "<]", 0), os.path.join(g, "select_e.png"), 22, 40)
        # Plymouth pieces (the splash script keeps its file names; rocket.png is the star now)
        pl = pr("boot", "plymouth", F)
        png(svg(1920, 1080, "", D), os.path.join(pl, "bg.png"), 1920, 1080)
        png(svg(44, 92, star(22, 46, 40, p["FG"])), os.path.join(pl, "rocket.png"), 44, 92)
        png(svg(260, 40, f'<text x="130" y="27" text-anchor="middle" font-family="{FONT}" font-size="18" font-weight="800" letter-spacing="5" fill="{p["ACCENT"]}">LAUNCH SEQUENCE</text>'),
            os.path.join(pl, "text.png"), 260, 40)
        png(svg(20, 20, f'<rect x="2" y="2" width="16" height="16" fill="{p["ACCENT"]}"/>'), os.path.join(pl, "dot_on.png"), 20, 20)
        png(svg(20, 20, f'<rect x="3" y="3" width="14" height="14" fill="none" stroke="{p["MUTED"]}" stroke-width="2"/>'), os.path.join(pl, "dot_off.png"), 20, 20)
        png(svg(16, 16, f'<text x="8" y="15" text-anchor="middle" font-family="{FONT}" font-size="18" font-weight="800" fill="{p["ACCENT"]}">*</text>'),
            os.path.join(pl, "bullet.png"), 16, 16)
        png(svg(380, 64, frame(2, 12, 376, 48, p["MUTED"], "passphrase", p["FG"], 14, p["BG"])), os.path.join(pl, "entry.png"), 380, 64)
        # folder icons
        fd = pr("extras", "icons", F + "-Icons", "places", "scalable")
        base = os.path.join(ROOT, "extras", "icons", F + "-Icons", "places", "scalable")
        if os.path.isdir(base):
            os.makedirs(fd, exist_ok=True)
            for f in sorted(os.listdir(base)):
                n = f[:-4]
                em = EMBLEM.get(pick(n))
                blue = n == "folder-blue"
                body, shade = (p["COOL"], p["MUTED"]) if blue else (p["ACCENT2"], p["ACCENT"])
                s = (f'<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 16 16" shape-rendering="crispEdges">'
                     f'<path d="{pix_path(FOLDER, "b")}" fill="{body}"/><path d="{pix_path(FOLDER, "h")}" fill="{p["FG"]}"/>'
                     f'<path d="{pix_path(FOLDER, "s")}" fill="{shade}"/><path d="{pix_path(FOLDER, "o")}" fill="{D}"/>'
                     + (f'<path d="{pix_path(em, "e", 6, 6)}" fill="{D}"/>' if em else "") + "</svg>\n")
                open(os.path.join(fd, f), "w").write(s)
        # Homarr background: planet low right
        hb, _, _ = planet_svg(p, key, 1250, 660, 18, 21, 26)
        tmp = pr("extras", "homarr", "_tmp.png")
        png(svg(2560, 1440, hb, D), tmp, 2560, 1440)
        run(["magick", tmp, "-quality", "88", pr("extras", "homarr", f"homarr-{key}.jpg")]); os.remove(tmp)
    # badge-bearing files (MK3 and MK2 sets)
    os.makedirs(pr("extras", "badges"), exist_ok=True)
    open(pr("extras", "badges", f"badge-{key}.svg"), "w").write(badge_svg(p, 220, 220) + "\n")
    pl = pr("boot", "plymouth", F)
    png(badge_svg(p, 300, 300), os.path.join(pl, "badge.png"), 300, 300)
    tmp = os.path.join(pl, "_splash.png")
    png(badge_svg(p, 300, 300, D), tmp, 300, 300)
    run(["magick", tmp, "-type", "TrueColor", "BMP3:" + os.path.join(pl, "splash.bmp")]); os.remove(tmp)
    print("built", F)


def pick(n):
    for pat, em in ((r"download", "down"), (r"music|sound", "note"), (r"home", "home"), (r"document", "doc"),
                    (r"image|photo|picture", "image"), (r"movie|video", "play")):
        if re.search(pat, n): return em
    if re.search(r"network|remote|share", n) and "public" not in n: return "net"
    for pat, em in ((r"new|drag", "plus"), (r"desktop", "screen"), (r"public", "globe"), (r"template", "tpl"),
                    (r"text", "text"), (r"visiting", "arrow")):
        if re.search(pat, n): return em
    return None


def templates():
    """Square corners and no mission stripe: derived from the new age templates so they stay in step."""
    src, dst = os.path.join(ROOT, "templates"), os.path.join(OUT, "templates")
    os.makedirs(dst, exist_ok=True)
    for f in ("rofi.rasi", "rofi-launcher.rasi", "rofi-clipboard.rasi", "waybar-style.css", "swaync.css", "sddm.values", "grub-theme.txt"):
        s = open(os.path.join(src, f)).read()
        s = re.sub(r"border-radius:\s*[^;]+;", "border-radius: 0px;", s)
        s = s.replace("children: [ top, message, listview, footer, stripe ];", "children: [ top, message, listview, footer ];")
        s = re.sub(r"^RoundCorners=\d+", "RoundCorners=0", s, flags=re.M)
        s = s.replace('text = "Select launch vehicle"', 'text = ""')  # the logo is drawn into background.png
        open(os.path.join(dst, f), "w").write(s)


if __name__ == "__main__":
    assert all(len(r) == 16 for v in PIX.values() for r in v) and all(len(r) == 16 for r in FOLDER), "pixel art must be 16x16"
    if os.path.isdir(OUT): shutil.rmtree(OUT)
    keys = sorted(f[:-8] for f in os.listdir(os.path.join(ROOT, "themes")) if f.endswith(".palette"))
    for k in keys: build(k)
    if BADGE == "MK3": templates()
