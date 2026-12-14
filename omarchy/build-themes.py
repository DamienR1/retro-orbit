#!/usr/bin/env python3
"""Build Omarchy themes from the Retro Orbit palettes and wallpapers.

    omarchy/build-themes.py [out dir]      (default: omarchy/themes)

One folder per palette, named retro-<theme>, in Omarchy 4.6's theme format:
  colors.toml     every color key Omarchy's templates use (terminal, btop, Chromium, Hyprland borders, ...)
  backgrounds/    the new-age wallpaper, the retro wallpaper, and the two animated loops when they exist
  preview.png     a screenshot (omarchy/previews/retro-<theme>.png) when there is one, else a wallpaper card

Install on Omarchy: copy a folder to ~/.config/omarchy/themes/, then `omarchy-theme-set retro-<theme>`
(or push each folder as its own git repo and use `omarchy-theme-install <url>`).
The palettes have no green, blue or magenta, so those are made from the palette's cool color with the hue turned.
"""
import colorsys
import os
import re
import shutil
import subprocess
import sys

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.abspath(sys.argv[1]) if len(sys.argv) > 1 else os.path.join(REPO, "omarchy", "themes")


def palette(path):
    vals = {}
    for line in open(path, encoding="utf-8"):
        m = re.match(r'^([A-Z0-9_]+)="([^"]*)"', line.strip())
        if m:
            vals[m.group(1)] = m.group(2)
    return vals


def rgb(h):
    h = h.lstrip("#")
    return [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]


def hexc(c):
    return "#%02x%02x%02x" % tuple(max(0, min(255, round(v * 255))) for v in c)


def mix(a, b, t):  # t=0: a, t=1: b
    return hexc([x + (y - x) * t for x, y in zip(rgb(a), rgb(b))])


def hls(h):
    return colorsys.rgb_to_hls(*rgb(h))


def from_hls(h, l, s):
    return hexc(colorsys.hls_to_rgb(h % 1, max(0, min(1, l)), max(0, min(1, s))))


def lighter(h, dl):
    x = hls(h)
    return from_hls(x[0], x[1] + dl, x[2])


def hue(base, degrees):  # the base color's lightness and saturation at another hue
    _, l, s = hls(base)
    return from_hls(degrees / 360, l, max(s, 0.35))


def colors_toml(p):
    bg, fg, acc = p["BG"], p["FG"], p["ACCENT"]
    cool = p["COOL"]
    mode = "light" if hls(bg)[1] > 0.5 else "dark"
    c = {
        "accent": acc,
        "selection": p.get("BG2", mix(bg, fg, 0.12)),
        "muted": p.get("MUTED", mix(bg, fg, 0.35)),
        "splash_accent": acc,
        "splash_foreground": fg,
        "background": bg,
        "dark_background": mix(bg, "#000000", 0.2),
        "darker_background": mix(bg, "#000000", 0.4),
        "lighter_background": p.get("BG2", mix(bg, fg, 0.08)),
        "foreground": fg,
        "dark_foreground": mix(fg, bg, 0.45),
        "light_foreground": mix(fg, "#ffffff", 0.15),
        "bright_foreground": mix(fg, "#ffffff", 0.3),
        "red": p["WARN"],
        "yellow": p["ACCENT2"],
        "orange": acc,
        "green": mix(hue(cool, 110), fg, 0.3),   # softened: fastfetch draws the Omarchy logo in it
        "cyan": cool,
        "blue": hue(cool, 232),
        "magenta": hue(cool, 300),
        "brown": mix(acc, "#000000", 0.45),
    }
    for k in ("red", "yellow", "green", "cyan", "blue", "magenta"):
        c["bright_" + k] = lighter(c[k], 0.1)
    order = ["accent", "selection", "muted", "", "splash_accent", "splash_foreground", "",
             "background", "dark_background", "darker_background", "lighter_background", "",
             "foreground", "dark_foreground", "light_foreground", "bright_foreground", "",
             "red", "yellow", "orange", "green", "cyan", "blue", "magenta", "brown", "",
             "bright_red", "bright_yellow", "bright_green", "bright_cyan", "bright_blue", "bright_magenta"]
    lines = ['# Retro Orbit: %s (built by retro-orbit/omarchy/build-themes.py)' % p.get("LABEL", ""),
             'mode = "%s"' % mode, ""]
    lines += ['%s = "%s"' % (k, c[k].lower()) if k else "" for k in order]
    return "\n".join(lines) + "\n"


def shell_toml(p):
    """Retro Orbit colors for the bar (omarchy/bar) and desktop widgets (omarchy/widgets), read by the shell as orbit.<key>."""
    keys = {"bar-bg": "BAR_BG", "bar-fg": "BAR_FG", "outline": "BAR_OUTLINE",
            "s1": "STRIPE1", "s2": "STRIPE2", "s3": "STRIPE3", "s4": "STRIPE4",
            # desktop widgets (omarchy/widgets/Theme.qml)
            "panel": "LAUNCHER_BG", "ink": "LAUNCHER_FG", "deep": "INPUT_BG", "accent-ink": "ON_ACCENT",
            "accent2": "ACCENT2", "cool": "COOL", "warn": "WARN",
            # the retro design's cards (dark btop boxes, like variants/retro/templates/widgets-theme.qml)
            "bg": "BG", "bg2": "BG2", "fg": "FG", "muted": "MUTED"}
    return "[orbit]\n" + "".join(f'{k} = "{p[v].lower()}"\n' for k, v in keys.items() if v in p)


def render(template, p):
    """A Retro Orbit template with {{KEY}}, {{KEY_HEX}}, {{KEY_RGB}} and {{KEY_RGBC}}
    filled from the palette, as retro-theme.sh's render() does."""
    t = open(os.path.join(REPO, "templates", template), encoding="utf-8").read()
    vals = dict(p)
    vals.setdefault("FONT", "JetBrainsMono Nerd Font")
    def fill(m):
        key, kind = m.group(1), m.group(2)
        v = vals.get(key, "#000000" if kind else "")
        if not kind:
            return v
        h = v.lstrip("#")
        r, g, b = (int(h[i:i + 2], 16) for i in (0, 2, 4))
        return {"_HEX": h, "_RGB": "%d;%d;%d" % (r, g, b), "_RGBC": "%d,%d,%d" % (r, g, b)}[kind]
    return re.sub(r"\{\{([A-Z0-9]+(?:_[A-Z0-9]+)*?)(_HEX|_RGBC|_RGB)?\}\}", fill, t)


def build(name):
    p = palette(os.path.join(REPO, "themes", name + ".palette"))
    d = os.path.join(OUT, "retro-" + name)
    shutil.rmtree(d, ignore_errors=True)
    os.makedirs(os.path.join(d, "backgrounds"))
    open(os.path.join(d, "colors.toml"), "w", encoding="utf-8").write(colors_toml(p))
    open(os.path.join(d, "shell.toml"), "w", encoding="utf-8").write(shell_toml(p))
    # the starship prompt and orbit-fetch's colors, copied in by the theme-set hook (omarchy/theme-set-hook)
    os.makedirs(os.path.join(d, "retro-orbit"))
    for tpl, out in (("starship.toml", "starship.toml"), ("fastfetch.jsonc", "fastfetch.jsonc")):
        open(os.path.join(d, "retro-orbit", out), "w", encoding="utf-8").write(render(tpl, dict(p, NAME=name)))
    # backgrounds sort by name: the first one is what the theme opens with
    src = [(os.path.join(REPO, "wallpapers", name + ".png"), "1-new-age.png"),
           (os.path.join(REPO, "variants", "retro", "wallpapers", name + ".png"), "2-retro.png"),
           (os.path.join(REPO, "wallpapers", "live", name + ".mp4"), "3-drifting-stars.mp4"),
           (os.path.join(REPO, "wallpapers", "live", name + "-ascii.mp4"), "4-ascii-planet.mp4")]
    for s, n in src:
        if os.path.isfile(s):
            # theme name in the file name: the Omarchy shell caches a background by path
            shutil.copy(s, os.path.join(d, "backgrounds", n.replace("-", "-" + name + "-", 1)))
    shot = os.path.join(REPO, "omarchy", "previews", "retro-%s.png" % name)
    prev = os.path.join(d, "preview.png")
    if os.path.isfile(shot):
        shutil.copy(shot, prev)
    else:  # wallpaper with a strip of the theme's colors
        strip = [p[k] for k in ("BG", "FG", "ACCENT", "ACCENT2", "COOL", "WARN")]
        args = ["magick", os.path.join(REPO, "wallpapers", name + ".png"), "-resize", "1280x720^",
                "-gravity", "center", "-extent", "1280x720", "("]
        for col in strip:
            args += ["-size", "%dx56" % (1280 // len(strip) + 1), "xc:" + col]
        args += ["+append", ")", "-gravity", "south", "-composite", prev]
        subprocess.run(args, check=True)
    return d


def selftest():
    p = {"BG": "#13233A", "FG": "#F3E6C8", "ACCENT": "#E8742C", "ACCENT2": "#E9B44C",
         "WARN": "#C8452C", "COOL": "#6FA8C7", "BG2": "#1B2E4B", "MUTED": "#3C5578"}
    t = colors_toml(p)
    keys = re.findall(r'^([a-z_]+) = "', t, re.M)
    assert 'mode = "dark"' in t and len(keys) == 28 and len(set(keys)) == 28, keys
    assert all(re.fullmatch(r"#[0-9a-f]{6}", v) for v in re.findall(r'= "(#[^"]*)"', t))
    g = hls(re.search(r'^green = "(#\w+)"', t, re.M).group(1))
    assert 0.25 < g[0] < 0.36, g  # really green


if __name__ == "__main__":
    selftest()
    names = sorted(f[:-8] for f in os.listdir(os.path.join(REPO, "themes"))
                   if f.endswith(".palette") and f != "custom.palette")
    for n in names:
        print(build(n))
