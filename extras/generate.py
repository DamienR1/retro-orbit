"""Build Retro Orbit cursors, folder icons and sounds.

Run from the repo root:  python3 extras/generate.py
Needs rsvg-convert, Pillow, numpy and ffmpeg. Output is committed, so the laptop needs none of them.

  extras/cursors/<File>-Cursor/cursors/*   Xcursor files (aliases are made on install)
  extras/icons/<File>-Icons/places/scalable/*.svg
  extras/sounds/*.ogg
"""
import io
import os
import struct
import subprocess
import sys
import wave

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path.insert(0, os.path.join(ROOT, "wallpapers"))
import generate as wall  # noqa: E402

KEYS = ["orbit", "expedition", "red-planet", "nebula", "aurora", "earthrise"]


def palette(key):
    vals = {}
    for line in open(os.path.join(ROOT, "themes", f"{key}.palette")):
        line = line.strip()
        if "=" in line and not line.startswith("#"):
            k, v = line.split("=", 1)
            vals[k] = v.strip('"')
    return vals


def svg_rgba(svg, size):
    png = subprocess.run(["rsvg-convert", "-w", str(size), "-h", str(size)],
                         input=svg.encode(), capture_output=True, check=True).stdout
    return Image.open(io.BytesIO(png)).convert("RGBA")


# ======================================================================= cursors
SIZES = [24, 32, 48, 64]


def cur_svg(body):
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="32" height="32" viewBox="0 0 32 32">{body}</svg>'


def shapes(F, O, A, W):
    arrow = (f'<path d="M5 3.5 L5 24.5 L10.2 19.6 L13.6 27.6 L17 26.1 L13.7 18.4 L20.6 18.4 Z" '
             f'fill="{F}" stroke="{O}" stroke-width="1.7" stroke-linejoin="round"/>')
    hand_d = ("M12.2 5.2 a1.9 1.9 0 0 1 3.8 0 V14.2 a1.8 1.8 0 0 1 3.6 0.4 a1.8 1.8 0 0 1 3.4 0.8 "
              "a1.8 1.8 0 0 1 3.3 1.1 V21.5 c0 4.2 -2.8 7 -7 7 h-1.6 c-2.8 0 -4.5 -1.2 -5.9 -3.4 L8 19.6 "
              "a1.8 1.8 0 0 1 2.9 -2.2 L12.2 19 Z")

    def hand(fill):
        return (f'<path d="{hand_d}" fill="{fill}" stroke="{O}" stroke-width="1.6" stroke-linejoin="round"/>'
                f'<path d="M16 15 v5 M19.6 15.5 v4.5 M23 16.5 v3.5" stroke="{O}" stroke-width="1.1" stroke-linecap="round"/>')

    def double(rot):
        d = "M3 16 L9 10 V13.5 H23 V10 L29 16 L23 22 V18.5 H9 V22 Z"
        return (f'<g transform="rotate({rot} 16 16)"><path d="{d}" fill="{F}" stroke="{O}" '
                f'stroke-width="1.6" stroke-linejoin="round"/></g>')

    beam = (f'<path d="M11.5 4.5 h9 M16 4.5 v23 M11.5 27.5 h9" stroke="{O}" stroke-width="5" stroke-linecap="round" fill="none"/>'
            f'<path d="M11.5 4.5 h9 M16 4.5 v23 M11.5 27.5 h9" stroke="{F}" stroke-width="2.2" stroke-linecap="round" fill="none"/>')
    cross = (f'<path d="M16 3 v26 M3 16 h26" stroke="{O}" stroke-width="4.6" stroke-linecap="round"/>'
             f'<path d="M16 3 v26 M3 16 h26" stroke="{F}" stroke-width="2" stroke-linecap="round"/>'
             f'<circle cx="16" cy="16" r="2.4" fill="{A}" stroke="{O}" stroke-width="1"/>')
    move = "".join(double(r) for r in (0, 90))
    noway = (f'<circle cx="16" cy="16" r="11" fill="none" stroke="{O}" stroke-width="6.4"/>'
             f'<circle cx="16" cy="16" r="11" fill="none" stroke="{W}" stroke-width="3.4"/>'
             f'<path d="M8.2 8.2 L23.8 23.8" stroke="{O}" stroke-width="6.4"/>'
             f'<path d="M8.2 8.2 L23.8 23.8" stroke="{W}" stroke-width="3.4"/>')
    helpq = (arrow + f'<circle cx="24.5" cy="24.5" r="6.3" fill="{A}" stroke="{O}" stroke-width="1.5"/>'
             f'<text x="24.5" y="28.4" text-anchor="middle" font-family="DejaVu Sans" font-weight="bold" '
             f'font-size="10" fill="{O}">?</text>')

    def orbit(frame, cx=16, cy=16, r=9, dot=3.1, wide=1.0):
        ang = 2 * np.pi * frame / 8 - np.pi / 2
        x, y = cx + r * np.cos(ang), cy + r * np.sin(ang)
        return (f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="none" stroke="{O}" stroke-width="{4.4*wide}"/>'
                f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="none" stroke="{F}" stroke-width="{2*wide}"/>'
                f'<circle cx="{cx}" cy="{cy}" r="{r*0.42}" fill="{A}" stroke="{O}" stroke-width="1.2"/>'
                f'<circle cx="{x:.2f}" cy="{y:.2f}" r="{dot}" fill="{F}" stroke="{O}" stroke-width="1.3"/>')

    def progress(frame):
        small = orbit(frame, cx=24, cy=24, r=5.2, dot=2, wide=0.7)
        return arrow + small

    return {
        # name: (frames, hotspot)
        "default": ([arrow], (5, 3.5)),
        "pointer": ([hand(F)], (14.1, 4)),
        "grab": ([hand(F)], (16, 14)),
        "grabbing": ([hand(A)], (16, 14)),
        "text": ([beam], (16, 16)),
        "vertical-text": ([f'<g transform="rotate(90 16 16)">{beam}</g>'], (16, 16)),
        "crosshair": ([cross], (16, 16)),
        "move": ([move], (16, 16)),
        "ew-resize": ([double(0)], (16, 16)),
        "ns-resize": ([double(90)], (16, 16)),
        "nwse-resize": ([double(45)], (16, 16)),
        "nesw-resize": ([double(-45)], (16, 16)),
        "not-allowed": ([noway], (16, 16)),
        "help": ([helpq], (5, 3.5)),
        "wait": ([orbit(i) for i in range(8)], (16, 16)),
        "progress": ([progress(i) for i in range(8)], (5, 3.5)),
    }


ALIASES = {
    "default": ["left_ptr", "arrow", "top_left_arrow", "context-menu", "copy", "alias", "zoom-in", "zoom-out",
                "dnd-move", "dnd-copy", "dnd-link", "center_ptr", "right_ptr", "draft_large", "draft_small",
                "dnd-ask", "link"],
    "pointer": ["hand", "hand1", "hand2", "pointing_hand", "9d800788f1b08800ae810202380a0822",
                "e29285e634086352946a0e7090d73106"],
    "grab": ["openhand", "fleur_grab"],
    "grabbing": ["closedhand", "dnd-none", "fcf21c00b30f7e3f83fe0dfd12e71cff"],
    "text": ["xterm", "ibeam"],
    "crosshair": ["cross", "tcross", "cell", "plus", "color-picker"],
    "move": ["fleur", "all-scroll", "size_all", "4498f0e0c1937ffe01fd06f973665830", "9081237383d90e509aa00f00170e968f"],
    "ew-resize": ["col-resize", "sb_h_double_arrow", "h_double_arrow", "size_hor", "left_side", "right_side",
                  "e-resize", "w-resize", "split_h", "14fef782d02440884392942c11205230",
                  "028006030e0e7ebffc7f7070c0600140"],
    "ns-resize": ["row-resize", "sb_v_double_arrow", "v_double_arrow", "size_ver", "top_side", "bottom_side",
                  "n-resize", "s-resize", "split_v", "2870a09082c103050810ffdffffe0204",
                  "00008160000006810000408080010102"],
    "nwse-resize": ["size_fdiag", "bd_double_arrow", "top_left_corner", "bottom_right_corner", "nw-resize",
                    "se-resize", "c7088f0f3e6c8088236ef8e1e3e70000"],
    "nesw-resize": ["size_bdiag", "fd_double_arrow", "top_right_corner", "bottom_left_corner", "ne-resize",
                    "sw-resize", "fcf1c3c7cd4491d801f1e1c78f100000"],
    "not-allowed": ["forbidden", "crossed_circle", "no-drop", "circle", "03b6e0fcb3499374a867c041f52298f0"],
    "help": ["question_arrow", "whats_this", "left_ptr_help", "d9ce0ab605698f320427677b458ad60b",
             "5c6cd98b3f3ebcb1f9c7f1c204630408"],
    "wait": ["watch"],
    "progress": ["left_ptr_watch", "half-busy", "08e8e1c95fe2fc01f976f1e063a24ccd",
                 "3ecb610c1bf2410f44200f48c40d3599", "00000000000000020006000e7e9ffc3f"],
}


def xcursor(frames, hot, path):
    chunks = []
    for size in SIZES:
        for svg in frames:
            im = svg_rgba(cur_svg(svg), size)
            a = np.asarray(im).astype(np.float32)
            a[..., :3] *= a[..., 3:4] / 255.0          # premultiply
            px = np.round(a).astype(np.uint8)
            bgra = px[..., [2, 1, 0, 3]].tobytes()
            hx, hy = round(hot[0] * size / 32), round(hot[1] * size / 32)
            delay = 80 if len(frames) > 1 else 0
            header = struct.pack("<9I", 36, 0xfffd0002, size, 1, size, size, hx, hy, delay)
            chunks.append((size, header + bgra))
    ntoc = len(chunks)
    out = struct.pack("<4sIII", b"Xcur", 16, 0x10000, ntoc)
    pos = 16 + ntoc * 12
    toc = b""
    for size, data in chunks:
        toc += struct.pack("<III", 0xfffd0002, size, pos)
        pos += len(data)
    with open(path, "wb") as f:
        f.write(out + toc + b"".join(d for _, d in chunks))


def cursors(key, p):
    name = f"{p['FILE']}-Cursor"
    base = os.path.join(HERE, "cursors", name)
    os.makedirs(os.path.join(base, "cursors"), exist_ok=True)
    for cname, (frames, hot) in shapes(p["FG"], p["BG"], p["ACCENT"], p["WARN"]).items():
        xcursor(frames, hot, os.path.join(base, "cursors", cname))
    with open(os.path.join(base, "index.theme"), "w") as f:
        f.write(f"[Icon Theme]\nName={name}\nComment=Retro Orbit cursor ({p['LABEL']})\nInherits=Adwaita\n")
    with open(os.path.join(base, "aliases"), "w") as f:
        for target, names in ALIASES.items():
            for n in names:
                f.write(f"{n} {target}\n")


# ======================================================================= icons
EMBLEMS = {
    "folder": "",
    "folder-documents": '<path d="M26 26 h10 l4 4 v12 h-14 Z M29 33 h8 M29 36.5 h8 M29 40 h6" fill="none" stroke="{c}" stroke-width="2.2" stroke-linejoin="round" stroke-linecap="round"/>',
    "folder-download": '<path d="M32 25 v13 M26.5 33 l5.5 5.5 l5.5 -5.5 M25 43 h14" fill="none" stroke="{c}" stroke-width="2.8" stroke-linecap="round" stroke-linejoin="round"/>',
    "folder-music": '<path d="M29 40 v-13 l10 -2 v12" fill="none" stroke="{c}" stroke-width="2.4" stroke-linejoin="round"/><circle cx="26.8" cy="40.5" r="2.8" fill="{c}"/><circle cx="36.8" cy="37.5" r="2.8" fill="{c}"/>',
    "folder-pictures": '<rect x="24" y="26" width="16" height="16" rx="2.5" fill="none" stroke="{c}" stroke-width="2.2"/><path d="M25.5 40 l5 -6 l4 4.5 l2.5 -2.5 l2.5 3" fill="none" stroke="{c}" stroke-width="2" stroke-linejoin="round"/><circle cx="35.5" cy="30.5" r="1.9" fill="{c}"/>',
    "folder-videos": '<rect x="24" y="27" width="16" height="14" rx="3" fill="none" stroke="{c}" stroke-width="2.2"/><path d="M30 30.5 v7 l6 -3.5 Z" fill="{c}"/>',
    "folder-home": '<path d="M24.5 34 l7.5 -7 l7.5 7 M27 32 v10 h10 v-10" fill="none" stroke="{c}" stroke-width="2.4" stroke-linejoin="round" stroke-linecap="round"/><rect x="30.3" y="36.5" width="3.4" height="5.5" fill="{c}"/>',
    "folder-desktop": '<rect x="24" y="26.5" width="16" height="11" rx="2" fill="none" stroke="{c}" stroke-width="2.2"/><path d="M29 42 h6 M32 37.5 v4.5" stroke="{c}" stroke-width="2.2" stroke-linecap="round"/>',
    "folder-templates": '<path d="M26 26 h10 l4 4 v12 h-14 Z" fill="none" stroke="{c}" stroke-width="2.2" stroke-dasharray="3 2.2" stroke-linejoin="round"/>',
    "folder-publicshare": '<circle cx="27" cy="34" r="2.6" fill="{c}"/><circle cx="37" cy="28.5" r="2.6" fill="{c}"/><circle cx="37" cy="39.5" r="2.6" fill="{c}"/><path d="M27 34 L37 28.5 M27 34 L37 39.5" stroke="{c}" stroke-width="2"/>',
    "folder-remote": '<circle cx="32" cy="34" r="7.5" fill="none" stroke="{c}" stroke-width="2.2"/><path d="M24.5 34 h15 M32 26.5 c-3.2 4 -3.2 11 0 15 M32 26.5 c3.2 4 3.2 11 0 15" fill="none" stroke="{c}" stroke-width="1.8"/>',
    "folder-open": "",
}
ICON_ALIASES = {
    "folder": ["inode-directory", "folder-visiting", "folder-drag-accept", "gtk-directory", "folder-blue",
               "folder-new"],
    "folder-documents": ["folder-document", "folder-text"],
    "folder-download": ["folder-downloads"],
    "folder-music": ["folder-sound"],
    "folder-pictures": ["folder-images", "folder-image", "folder-photos"],
    "folder-videos": ["folder-video", "folder-movies"],
    "folder-home": ["user-home", "go-home", "folder_home"],
    "folder-desktop": ["user-desktop"],
    "folder-templates": ["folder-template"],
    "folder-publicshare": ["folder-public", "folder-share"],
    "folder-remote": ["folder-network", "network-workgroup"],
    "folder-open": ["folder-drag-accept-open"],
}


def folder_svg(p, stripes, emblem, opened=False):
    back, front, out, ink = p["MUTED"], p["ACCENT"], p["BG"], p["BG"]
    s = stripes
    front_d = ("M4 25 a4 4 0 0 1 4 -4 h48 a4 4 0 0 1 4 4 v24 a4 4 0 0 1 -4 4 H8 a4 4 0 0 1 -4 -4 Z" if not opened
               else "M9 25 a4 4 0 0 1 4 -4 h46 a3 3 0 0 1 2.8 3.9 l-6.8 25.3 a4 4 0 0 1 -3.9 2.8 H6.8 a3 3 0 0 1 -2.9 -3.7 Z")
    return f"""<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 64 64">
<defs><clipPath id="f"><path d="{front_d}"/></clipPath></defs>
<path d="M6 15 a4 4 0 0 1 4 -4 h13 a3 3 0 0 1 2.2 1 l3.6 4 h25.2 a4 4 0 0 1 4 4 v28 H6 Z" fill="{back}" stroke="{out}" stroke-width="2.4" stroke-linejoin="round"/>
<path d="{front_d}" fill="{front}"/>
<g clip-path="url(#f)">
<rect x="0" y="41" width="64" height="2.6" fill="{s[0]}"/><rect x="0" y="43.6" width="64" height="2.6" fill="{s[1]}"/>
<rect x="0" y="46.2" width="64" height="2.6" fill="{s[2]}"/><rect x="0" y="48.8" width="64" height="2.6" fill="{s[3]}"/>
</g>
<path d="{front_d}" fill="none" stroke="{out}" stroke-width="2.4" stroke-linejoin="round"/>
<g transform="translate(0 -3)">{emblem.format(c=ink)}</g>
</svg>"""


def icons(key, p):
    name = f"{p['FILE']}-Icons"
    base = os.path.join(HERE, "icons", name, "places", "scalable")
    os.makedirs(base, exist_ok=True)
    stripes = wall.THEMES[key]["stripes"]
    for icon, emblem in EMBLEMS.items():
        svg = folder_svg(p, stripes, emblem, opened=(icon == "folder-open"))
        open(os.path.join(base, f"{icon}.svg"), "w").write(svg)
        for alias in ICON_ALIASES.get(icon, []):
            open(os.path.join(base, f"{alias}.svg"), "w").write(svg)
    # index.theme is written on install (Inherits = your current icon theme)


# ======================================================================= sounds
RATE = 44100


def tone(freq, dur, vol=0.5, shape="square", attack=0.004, release=0.06, slide=None):
    n = int(RATE * dur)
    t = np.arange(n) / RATE
    f = np.full(n, float(freq)) if slide is None else np.linspace(freq, slide, n)
    phase = 2 * np.pi * np.cumsum(f) / RATE
    if shape == "square":
        # soft square: a few odd harmonics, less harsh than a hard square
        w = np.sin(phase) + np.sin(3 * phase) / 3 + np.sin(5 * phase) / 5 * 0.6
        w /= 1.35
    elif shape == "tri":
        w = 2 / np.pi * np.arcsin(np.sin(phase))
    else:
        w = np.sin(phase)
    env = np.ones(n)
    a, r = min(int(RATE * attack), n // 4), min(int(RATE * release), n // 2)
    env[:a] = np.linspace(0, 1, a)
    if r:
        env[-r:] *= np.linspace(1, 0, r)
    return w * env * vol


def rest(dur):
    return np.zeros(int(RATE * dur))


def write_ogg(samples, name):
    samples = np.concatenate([samples, rest(0.05)])
    peak = np.max(np.abs(samples)) or 1
    samples = samples / peak * 0.42                       # about -7.5 dBFS, gentle
    pcm = (samples * 32767).astype(np.int16)
    wav = os.path.join("/tmp", f"retro-{name}.wav")
    with wave.open(wav, "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(RATE); w.writeframes(pcm.tobytes())
    out = os.path.join(HERE, "sounds", f"{name}.ogg")
    os.makedirs(os.path.dirname(out), exist_ok=True)
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-c:a", "libvorbis", "-q:a", "4", out], check=True)


def sounds():
    write_ogg(tone(1320, 0.05, shape="tri", release=0.035), "volume")
    write_ogg(np.concatenate([tone(880, 0.075, release=0.03), rest(0.035), tone(1320, 0.11, release=0.07)]),
              "notification")
    write_ogg(np.concatenate([tone(1760, 0.03, shape="tri"), tone(1320, 0.03, shape="tri"),
                              tone(990, 0.06, shape="tri", release=0.05)]), "screenshot")
    write_ogg(np.concatenate([tone(330, 0.12, release=0.03), rest(0.03), tone(247, 0.2, release=0.1)]), "error")
    notes = [523, 659, 784, 1047]
    launch = np.concatenate([np.concatenate([tone(f, 0.09, shape="tri", release=0.04), rest(0.015)]) for f in notes])
    sweep = tone(1047, 0.45, vol=0.35, shape="sine", slide=1568, release=0.3)
    write_ogg(np.concatenate([launch, sweep]), "login")


if __name__ == "__main__":
    for k in KEYS:
        p = palette(k)
        cursors(k, p)
        icons(k, p)
        print("built", p["FILE"])
    sounds()
    print("built sounds")
