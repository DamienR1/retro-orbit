"""Build the Retro Orbit wlogout themes (icons, background, style, layout).

Run from the repo root:  python3 wlogout/generate.py
Needs rsvg-convert and Pillow. Output goes to wlogout/Retro-<Name>/ and is committed,
so the laptop doesn't need either tool.
"""
import os
import subprocess
from PIL import Image, ImageEnhance

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)

THEMES = {
    "orbit":      dict(file="Retro-Orbit", btn="#F3E6C8", ol="#13233A", icon="#13233A",
                       hov="#E8742C", hovicon="#13233A", label="#F3E6C8"),
    "expedition": dict(file="Retro-Expedition", btn="#F1EADB", ol="#A9A49A", icon="#1E3A78",
                       hov="#D9452E", hovicon="#F1EADB", label="#F1EADB"),
    "red-planet": dict(file="Retro-Red-Planet", btn="#1A2140", ol="#D9412B", icon="#F2E3C6",
                       hov="#D9412B", hovicon="#F2E3C6", label="#F2E3C6"),
    "nebula":     dict(file="Retro-Nebula", btn="#F1E6F7", ol="#2A1F4D", icon="#2A1F4D",
                       hov="#7B3FB0", hovicon="#F1E6F7", label="#F1E6F7"),
    "aurora":     dict(file="Retro-Aurora", btn="#EAF2DC", ol="#133029", icon="#133029",
                       hov="#2A7550", hovicon="#EAF2DC", label="#EAF2DC"),
    "earthrise":  dict(file="Retro-Earthrise", btn="#EEF3E6", ol="#17335A", icon="#0E2A4A",
                       hov="#1F6FA3", hovicon="#EEF3E6", label="#EEF3E6"),
    "solar":      dict(file="Retro-Solar", btn="#F5CE45", ol="#1C1810", icon="#1C1810",
                       hov="#1C1810", hovicon="#F5CE45", label="#F7EED3"),
    "stardust":   dict(file="Retro-Stardust", btn="#FFD1E3", ol="#2A1530", icon="#2A1530",
                       hov="#FF6FA8", hovicon="#2A1530", label="#FCE6EF"),
    "eclipse":    dict(file="Retro-Eclipse", btn="#E6E6E6", ol="#131313", icon="#131313",
                       hov="#131313", hovicon="#E6E6E6", label="#EDEDED"),
}

# Icons drawn around (0,0) at "mockup" scale; scaled up 3.3x into a 300x360 tile.
ICONS = {
    "lock": ('<rect x="-11" y="-3" width="22" height="17" rx="3" fill="{c}"/>'
             '<path d="M-7 -3 v-6 a7 7 0 0 1 14 0 v6" stroke="{c}" stroke-width="3" fill="none"/>'),
    "reboot": ('<path d="M12 -6 A13 13 0 1 0 12 8" stroke="{c}" stroke-width="3.5" fill="none"/>'
               '<path d="M7 -11 L13 -6 L6 -3" stroke="{c}" stroke-width="3.5" fill="none"/>'),
    "shutdown": ('<path d="M-8 -8 A12 12 0 1 0 8 -8" stroke="{c}" stroke-width="3.5" fill="none"/>'
                 '<path d="M0 -15 v14" stroke="{c}" stroke-width="3.5" fill="none"/>'),
    "logout": ('<path d="M-3 -12 h-9 v24 h9" stroke="{c}" stroke-width="3.5" fill="none"/>'
               '<path d="M-4 0 h16 M6 -6 l6 6 l-6 6" stroke="{c}" stroke-width="3.5" fill="none"/>'),
    "suspend": '<path d="M6 -13 A13 13 0 1 0 13 6 A10 10 0 0 1 6 -13 Z" fill="{c}" stroke="{c}" stroke-width="1.5"/>',
    "hibernate": '<path d="M0 -14 v28 M-12 -7 l24 14 M-12 7 l24 -14" stroke="{c}" stroke-width="3.2" fill="none"/>',
}
LABELS = {"lock": "Lock", "reboot": "Reboot", "shutdown": "Shutdown",
          "logout": "Logout", "suspend": "Suspend", "hibernate": "Hibernate"}


def tile(name, t, hover):
    fill = t["hov"] if hover else t["btn"]
    ic = t["hovicon"] if hover else t["icon"]
    label = LABELS[name]
    pill = ""
    lab_col = t["label"]
    if hover:
        w = 34 + len(label) * 17
        pill = f'<rect x="{150 - w / 2}" y="282" width="{w}" height="50" rx="25" fill="{t["hov"]}"/>'
        lab_col = t["hovicon"]
    return f"""<svg xmlns="http://www.w3.org/2000/svg" width="300" height="360" viewBox="0 0 300 360">
<circle cx="150" cy="140" r="112" fill="{fill}" stroke="{t['ol']}" stroke-width="13"/>
<g transform="translate(150 140) scale(3.3)" stroke-linecap="round" stroke-linejoin="round">{ICONS[name].format(c=ic)}</g>
{pill}
<text x="150" y="318" text-anchor="middle" font-family="DejaVu Sans" font-weight="bold" font-size="30"
      fill="{lab_col}">{label}</text>
</svg>"""


STYLE = """/* ---- Retro Orbit · {file} wlogout theme ---- */
/* Sticker-badge buttons over the matching Retro wallpaper (dimmed).
   Pick it in the KoolDots wlogout theme picker, or let retro-theme switch it for you. */

window {{
    font-family: "JetBrainsMono Nerd Font", sans-serif;
    color: transparent;
    background-image: image(url("./bg.png"));
    background-size: cover;
    background-position: center;
}}

button {{
    background-repeat: no-repeat;
    background-position: center 70%;
    background-size: 200px;
    background-color: transparent;
    border: none;
    box-shadow: none;
    color: transparent;
    outline-style: none;
    transition: all 0.2s cubic-bezier(0.16, 1, 0.3, 1);
}}

button:focus,
button:hover {{
    background-size: 216px;
    background-color: transparent;
    border: none;
    outline-style: none;
}}

button:active {{
    background-size: 194px;
}}

#lock {{ background-image: image(url("./icons/lock.png")); }}
#lock:hover, #lock:focus {{ background-image: image(url("./icons/lock-hover.png")); }}

#reboot {{ background-image: image(url("./icons/reboot.png")); }}
#reboot:hover, #reboot:focus {{ background-image: image(url("./icons/reboot-hover.png")); }}

#shutdown {{ background-image: image(url("./icons/shutdown.png")); }}
#shutdown:hover, #shutdown:focus {{ background-image: image(url("./icons/shutdown-hover.png")); }}

#logout {{ background-image: image(url("./icons/logout.png")); }}
#logout:hover, #logout:focus {{ background-image: image(url("./icons/logout-hover.png")); }}

#suspend {{ background-image: image(url("./icons/suspend.png")); }}
#suspend:hover, #suspend:focus {{ background-image: image(url("./icons/suspend-hover.png")); }}

#hibernate {{ background-image: image(url("./icons/hibernate.png")); }}
#hibernate:hover, #hibernate:focus {{ background-image: image(url("./icons/hibernate-hover.png")); }}
"""

LAYOUT = """{
    "label" : "lock",
    "action" : "$HOME/.config/hypr/scripts/LockScreen.sh",
    "text" : "Lock",
    "keybind" : "l"
}
{
    "label" : "reboot",
    "action" : "systemctl reboot",
    "text" : "Reboot",
    "keybind" : "r"
}
{
    "label" : "shutdown",
    "action" : "systemctl poweroff",
    "text" : "Shutdown",
    "keybind" : "s"
}
{
    "label" : "logout",
    "action" : "$HOME/.config/hypr/scripts/Logout.sh",
    "text" : "Logout",
    "keybind" : "e"
}
{
    "label" : "suspend",
    "action" : "systemctl suspend",
    "text" : "Suspend",
    "keybind" : "u"
}
{
    "label" : "hibernate",
    "action" : "systemctl hibernate",
    "text" : "Hibernate",
    "keybind" : "h"
}
"""


def build(key, t):
    out = os.path.join(HERE, t["file"])
    icons = os.path.join(out, "icons")
    os.makedirs(icons, exist_ok=True)
    for name in ICONS:
        for hover in (False, True):
            svg = tile(name, t, hover)
            dst = os.path.join(icons, f"{name}{'-hover' if hover else ''}.png")
            subprocess.run(["rsvg-convert", "-w", "300", "-h", "360", "-o", dst],
                           input=svg.encode(), check=True)
    # background: the matching wallpaper, dimmed so the buttons read clearly
    wall = Image.open(os.path.join(ROOT, "wallpapers", f"{key}.png")).convert("RGB")
    ImageEnhance.Brightness(wall).enhance(0.68).save(os.path.join(out, "bg.png"), optimize=True)
    open(os.path.join(out, "style.css"), "w").write(STYLE.format(file=t["file"]))
    open(os.path.join(out, "layout"), "w").write(LAYOUT)
    print("built", t["file"])


if __name__ == "__main__":
    for k, v in THEMES.items():
        build(k, v)
