"""Build the "retro" design: the btop / ASCII-art look, as an overlay on the new age files.

    python3 variants/make_retro.py        → variants/retro/      (MK3 badge, every file)
    python3 variants/make_retro.py MK2    → variants/retro-mk2/  (only the files that carry the badge)

install.sh copies variants/retro/ over the installed files when the design is "retro"
(retro-theme --design retro), then variants/retro-<badge>/ when that exists.
Needs rsvg-convert and ImageMagick (magick). Output is committed, so installs need neither.
"""
import os, re, shutil, subprocess, sys
from xml.sax.saxutils import escape

BADGE = (sys.argv[1] if len(sys.argv) > 1 else "MK3").upper()
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(HERE)
OUT = os.path.join(HERE, "retro" if BADGE == "MK3" else "retro-" + BADGE.lower())
sys.path.insert(0, os.path.join(ROOT, "lib"))
import ascii_planet as ap  # noqa: E402
from ascii_planet import FONT, CW, deep, text_rows, planet_svg  # noqa: E402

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
    return ap.palette(os.path.join(ROOT, "themes", key + ".palette"))


def run(args, data=None):
    subprocess.run(args, input=data, check=True)


def png(svg, path, w, h):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    run(["rsvg-convert", "-w", str(w), "-h", str(h), "-o", path], svg.encode())


def svg(w, h, body, bg=None):
    rect = f'<rect width="{w}" height="{h}" fill="{bg}"/>' if bg else ""
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}">{rect}{body}</svg>'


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
def build(key):
    p = palette(key); F = p["FILE"]; D = deep(p["BG"])
    pr = lambda *a: os.path.join(OUT, *a)
    badge_only = BADGE != "MK3"
    if not badge_only:
        # wallpaper: ringed planet on the darkest shade
        png(ap.wallpaper_svg(p, key), pr("wallpapers", key + ".png"), 1920, 1080)
        # the animated wallpaper is built on the computer from lib/ascii_planet.py (live-wallpaper.sh)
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


def rofi_retro(s):
    """Rofi as in the canvas mockup: dark panel with a thin cream frame, outlined search line,
    borderless items, the selection filled with the accent, cool key hints under a dashed rule."""
    for a, b in (("panel:    {{LAUNCHER_BG}}", "panel:    {{BG}}"), ("ink:      {{LAUNCHER_FG}}", "ink:      {{FG}}"),
                 ("input:    {{INPUT_BG}}", "input:    {{BG}}"), ("outline:  {{BAR_OUTLINE}}", "outline:  {{MUTED}}"),
                 ("outline:  {{BAR_BORDER}}", "outline:  {{MUTED}}"), ("sel:      {{MENU_SEL}}", "sel:      {{ACCENT}}"),
                 ("onsel:    {{MENU_SEL_FG}}", "onsel:    {{BG}}"), ("onorange: {{ON_ACCENT}}", "onorange: {{BG}}"),
                 ("muted:    {{MUTED}}", "muted:    {{COOL}}"), ('font: "JetBrainsMono Nerd Font Bold 11"', 'font: "JetBrainsMono Nerd Font 11"')):
        s = s.replace(a, b)
    s = re.sub(r"(window \{[^}]*?)border: \d+px;(\s*)border-color: @outline;", r"\1border: 1px;\2border-color: @cream;", s)
    s = re.sub(r"(inputbar \{[^}]*?background-color: @input;)", r"\1\n    border: 1px;\n    border-color: @outline;", s)
    s = re.sub(r"(\nelement \{[^}]*?)border-color: @outline;", r"\1border-color: transparent;", s)
    s = re.sub(r"border: 3px 0px 0px 0px;", "border: 1px 0px 0px 0px dash;", s)
    s = re.sub(r"border: [34]px;", "border: 1px;", s)
    return s


RETRO_SWAYNC = """
/* ---------- retro: btop boxes (added by variants/make_retro.py) ---------- */
* { font-weight: normal; }
.summary { font-weight: bold; }
.notification { background-color: {{BG}}; background-image: none; color: {{FG}}; border: 1px solid {{COOL}}; padding: 4px 10px 4px 6px; }
.critical .notification, .notification.critical { border-color: {{WARN}}; }
.notification-default-action, .notification-default-action:hover, .summary { color: {{FG}}; }
.body { color: {{COOL}}; }
.time { color: {{ACCENT2}}; }
.notification-content .image { background: transparent; border: 1px solid {{MUTED}}; padding: 5px; }
/* the level as a row of blocks, like btop's meters */
progressbar trough { min-height: 10px; border: none; background-color: transparent;
  background-image: repeating-linear-gradient(to right, {{MUTED}} 0px, {{MUTED}} 8px, transparent 8px, transparent 11px); }
progressbar progress { min-height: 10px; background-color: transparent;
  background-image: repeating-linear-gradient(to right, {{ACCENT}} 0px, {{ACCENT}} 8px, transparent 8px, transparent 11px); }
.close-button { background: transparent; color: {{COOL}}; border: 1px solid {{MUTED}}; }
.close-button:hover { background: {{WARN}}; color: {{BG}}; }
.notification-action, .notification-action:first-child, .notification-action:last-child { background: transparent; color: {{ACCENT}}; border: 1px solid {{MUTED}}; }
.notification-action:hover { background: {{ACCENT}}; color: {{BG}}; }
.control-center { background: {{BG}}; color: {{FG}}; border: 1px solid {{FG}}; }
.widget-title>button { background: transparent; color: {{ACCENT}}; border: 1px solid {{MUTED}}; }
.widget-title>button:hover { background: {{WARN}}; color: {{BG}}; }
"""


def swaync_retro(s):
    """Notifications as in the canvas mockup: square 1px boxes on the theme background, block level bar."""
    return re.sub(r"border: [34]px solid", "border: 1px solid", s) + RETRO_SWAYNC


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
        if f.startswith("rofi"):
            s = rofi_retro(s)
        if f == "swaync.css":
            s = swaync_retro(s)
        open(os.path.join(dst, f), "w").write(s)
    # desktop widgets: btop boxes on the theme background, light text, cool labels (widgets/*.qml check Theme.retro)
    s = open(os.path.join(src, "widgets-theme.qml")).read()
    for a, b in (('panel:    "{{LAUNCHER_BG}}"', 'panel:    "{{BG}}"'), ('ink:      "{{LAUNCHER_FG}}"', 'ink:      "{{FG}}"'),
                 ('outline:  "{{BAR_OUTLINE}}"', 'outline:  "{{MUTED}}"'), ('deep:     "{{INPUT_BG}}"', 'deep:     "{{BG2}}"'),
                 ('accentInk: "{{ON_ACCENT}}"', 'accentInk: "{{BG}}"'), ('muted:    "{{MUTED}}"', 'muted:    "{{COOL}}"'),
                 ('property bool retro: false', 'property bool retro: true')):
        assert a in s, a
        s = s.replace(a, b)
    open(os.path.join(dst, "widgets-theme.qml"), "w").write(s)


if __name__ == "__main__":
    assert all(len(r) == 16 for v in PIX.values() for r in v) and all(len(r) == 16 for r in FOLDER), "pixel art must be 16x16"
    if os.path.isdir(OUT): shutil.rmtree(OUT)
    keys = sorted(f[:-8] for f in os.listdir(os.path.join(ROOT, "themes")) if f.endswith(".palette"))
    for k in keys: build(k)
    if BADGE == "MK3": templates()
