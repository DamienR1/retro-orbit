#!/usr/bin/env python3
"""Theme-coloured notification icons for KoolDots' Volume.sh / Brightness.sh (same file names).

    notify_icons.py <palette file> <new-age|retro> <out dir>

New age: rounded stroke icons in the sticker badge's ink (BAR_PILL_FG), mute ones too.
Retro: square-cornered strokes in ACCENT, mute in WARN (they sit in a 1px btop box).
Rendered with rsvg-convert at 96 px.
"""
import math, os, re, subprocess, sys

SPEAKER = "M4 9h4l5-4v14l-5-4H4z"
WAVE1, WAVE2, WAVE3 = "M16.5 9.5a3.5 3.5 0 0 1 0 5", "M19 7a6.5 6.5 0 0 1 0 10", "M19.5 4a10 10 0 0 1 0 16"
MIC = '<rect x="9" y="3" width="6" height="11" rx="3"/><path d="M5 11a7 7 0 0 0 14 0M12 18v3M8.5 21h7"/>'


def sun(level):
    """sun whose rays grow with the brightness level (0–100)"""
    rays = []
    for i in range(8):
        a = i * 45
        r2 = 6.5 + 3.5 * level / 100
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
        rays.append(f"M{12 + 6 * c:.2f} {12 + 6 * s:.2f}L{12 + r2 * c:.2f} {12 + r2 * s:.2f}")
    fill = ' fill="currentColor"' if level >= 100 else ""
    return f'<circle cx="12" cy="12" r="3.6"{fill}/><path d="{" ".join(rays)}"/>'


def icons():
    p = lambda *d: "".join(f'<path d="{x}"/>' for x in d)
    out = {
        "volume-low": (p(SPEAKER, WAVE1), False),
        "volume-mid": (p(SPEAKER, WAVE1, WAVE2), False),
        "volume-high": (p(SPEAKER, WAVE1, WAVE3), False),
        "volume-mute": (p(SPEAKER, "M16.5 9.5l5 5", "M21.5 9.5l-5 5"), True),
        "microphone": (MIC, False),
        "microphone-mute": (MIC + p("M4 4l16 16"), True),
        "music": ('<path d="M9 18V5l11-2v13"/><circle cx="6" cy="18" r="3"/><circle cx="17" cy="16" r="3"/>', False),
    }
    for n in (20, 40, 60, 80, 100):
        out[f"brightness-{n}"] = (sun(n), False)
    return out


def main(palette, design, outdir):
    pal = dict(re.findall(r'^([A-Z_0-9]+)="([^"]*)"', open(palette).read(), re.M))
    retro = design == "retro"
    ink = pal["ACCENT"] if retro else pal["BAR_PILL_FG"]
    warn = pal["WARN"] if retro else ink   # new age: the green / yellow badge makes orange hard to read
    cap, join, width = ("square", "miter", 2.0) if retro else ("round", "round", 2.4)
    os.makedirs(outdir, exist_ok=True)
    for name, (body, muted) in icons().items():
        svg = (f'<svg xmlns="http://www.w3.org/2000/svg" width="96" height="96" viewBox="0 0 24 24" fill="none" '
               f'stroke="{warn if muted else ink}" color="{warn if muted else ink}" stroke-width="{width}" '
               f'stroke-linecap="{cap}" stroke-linejoin="{join}"><!-- Retro Orbit -->{body}</svg>')
        dst = os.path.join(outdir, name + ".png")
        subprocess.run(["rsvg-convert", "-w", "96", "-h", "96", "-o", dst + ".tmp"], input=svg.encode(), check=True)
        os.replace(dst + ".tmp", dst)


if __name__ == "__main__":
    assert len(icons()) == 12, "Volume.sh / Brightness.sh use 12 icons"
    main(*sys.argv[1:4])
