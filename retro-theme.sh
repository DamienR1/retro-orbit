#!/usr/bin/env bash
# Retro Orbit theme switcher (Hyprland, Lua config shipped by Retro Orbit itself)
#
#   retro-theme                → pick a theme from a Rofi menu (everything else: SUPER+SPACE, the Retro Orbit menu)
#   retro-theme red-planet     → switch everything to one theme
#   retro-theme --list         → list themes
#   retro-theme --render       → (re)write every theme's files, apply nothing
#   retro-theme --reapply      → re-apply the current theme
#   retro-theme --startup      → (runs at login) wallpaper, borders, cursor, widgets
#   retro-theme --restore-lock → put the lock screen you had before Retro Orbit back (until the next theme switch)
#   retro-theme --login        → apply the current theme to the SDDM login screen (asks for your password)
#   retro-theme --restore-login → put the original SDDM login screen back
#   retro-theme --boot         → theme the GRUB menu + Plymouth boot splash (asks for your password)
#   retro-theme --restore-boot → put the original boot screens back
#   retro-theme --snapshots    → snapshot the system before/after every pacman update, bootable from GRUB (btrfs; asks for your password)
#   retro-theme --apps         → one-time setup so GTK/Qt apps use the Retro colors (asks for your password)
#   retro-theme --restore-apps → put the original notification, GTK and Qt styling back
#   retro-theme --live on|off  → animate the wallpaper: drifting stars (new age) or the turning ASCII planet (retro); only on the charger
#   retro-theme --fuel test|off|on → low-battery "fuel" alerts and the charger "docked" chime
#   retro-theme --spotify      → theme the Spotify desktop app with Spicetify (follows theme switches)
#   retro-theme --restore-spotify / --restore-discord → put those apps back to their own look
#   retro-theme --steam        → Steam theme (needs Millennium); --restore-steam puts Steam back
#   retro-theme --millennium   → install Millennium, the Steam theme loader (upstream release; asks for your password)
#   retro-theme --discord      → (re)apply the Discord theme for Vencord / Vesktop (done automatically on switches)
#   retro-theme --design retro|new-age → retro (btop / ASCII-art look) or new age (stripes and sticker badges) designs
#   retro-theme --autohide on|off → hide the bar while the focused workspace has no windows
#   retro-theme --animations   → use the Retro Orbit docking window animations
#   retro-theme --restore-animations → back to the plain default animations
#   retro-theme --layout [classic|islands|patches|split|btop|panels|btop-bottom|panels-bottom] → bar layout (menu without a name; also SUPER+ALT+B);
#                                btop and panels belong to the retro design, the others to new age
#   retro-theme --clock 12|24  → 12-hour or 24-hour clocks in the bar
#   retro-theme --sounds on|off|toggle → system sound effects (volume, screenshot, login chime); fuel alerts still sound
#   retro-theme --obsidian <vault>|off → Obsidian in the theme colors: a CSS snippet in that vault (follows theme switches)
#   retro-theme --opacity solid|default → every window 100% opaque, or slightly see-through when unfocused
#   retro-theme --font [name]  → one font for the bar, menus, terminal, lock screen and widgets (menu without a name)
#   retro-theme --from-wallpaper [image] → a "Custom" theme with colors taken from a wallpaper (default: the current one)
#   retro-theme --previews on|off → theme picker as a grid of previews, or a plain list
#   retro-theme --browsers     → Chromium, Brave and Chrome toolbars follow the theme (one-time setup, asks for your password)
#
# Keys: SUPER+SPACE the Retro Orbit menu · SUPER+ALT+B bar layout · SUPER+D launcher · SUPER+ALT+V clipboard

set -uo pipefail

RETRO_DIR="${RETRO_DIR:-${XDG_CONFIG_HOME:-$HOME/.config}/retro-orbit}"
HYPR="${XDG_CONFIG_HOME:-$HOME/.config}/hypr"
WLOGOUT_THEMES="${XDG_CONFIG_HOME:-$HOME/.config}/wlogout/themes"
PICTURES_DIR="$(xdg-user-dir PICTURES 2>/dev/null || echo "$HOME/Pictures")"
WALLDIR="$PICTURES_DIR/wallpapers"
STATE="$RETRO_DIR/current"
FONT="$(head -n1 "$RETRO_DIR/font" 2>/dev/null)"; FONT="${FONT:-JetBrainsMono Nerd Font}"   # retro-theme --font
# Spicetify's own installer puts it in ~/.spicetify (not on the PATH the bar button runs with)
case ":$PATH:" in *":$HOME/.spicetify:"*) ;; *) [ -d "$HOME/.spicetify" ] && PATH="$PATH:$HOME/.spicetify" ;; esac

themes() { for f in "$RETRO_DIR"/themes/*.palette; do basename "$f" .palette; done; }
label_of() { ( source "$RETRO_DIR/themes/$1.palette"; echo "$LABEL" ); }
hex_rgb() { local h="${1#\#}"; printf '%d;%d;%d' "0x${h:0:2}" "0x${h:2:2}" "0x${h:4:2}"; }

sddm_dir() {
  local d
  for d in /usr/share/sddm/themes/simple_sddm_2 /run/current-system/sw/share/sddm/themes/simple_sddm_2; do
    [ -f "$d/theme.conf" ] && { echo "$d"; return 0; }
  done
  return 1
}

apply_login() {  # apply_login [noninteractive]  (palette must be loaded)
  local dir; dir="$(sddm_dir)" || { echo "SDDM theme simple_sddm_2 not found — skipped the login screen"; return 1; }
  render sddm.values "$RETRO_DIR/sddm.values"
  # Once --login has linked the login screen's files to a folder you own, no password is needed.
  local target; target="$(readlink -f "$dir/theme.conf")"
  if [ -L "$dir/theme.conf" ] && [ -w "$target" ] && [ "${1:-}" != "setup" ]; then
    bash "$RETRO_DIR/sddm-apply.sh" "$dir" "$RETRO_DIR/sddm.values" "$WALLDIR/$FILE.png" && return 0
  fi
  if [ "${1:-}" = "noninteractive" ]; then
    # Something replaced the link with a root-owned file. Re-link quietly if sudo still remembers
    # the password; otherwise the switch notification asks for `retro-theme --login`.
    sudo -n bash "$RETRO_DIR/sddm-apply.sh" "$dir" "$RETRO_DIR/sddm.values" "$WALLDIR/$FILE.png" "$(id -un)" \
      >/dev/null 2>&1 && return 0
    return 1
  fi
  if sudo bash "$RETRO_DIR/sddm-apply.sh" "$dir" "$RETRO_DIR/sddm.values" "$WALLDIR/$FILE.png" "$(id -un)"; then
    touch "$RETRO_DIR/.login-enabled"
    return 0
  fi
  return 1
}

apply_colors() {  # palette must be loaded
  # cava: bars climb the mission stripe (bottom to top), redrawn live in open cava windows
  local cava_cfg="$HOME/.config/cava/config"
  if [ -f "$cava_cfg" ]; then
    python3 - "$cava_cfg" "$STRIPE1" "$STRIPE2" "$STRIPE3" "$STRIPE4" <<'PY' 2>/dev/null || true
import re, sys
p, *cols = sys.argv[1:]
s = open(p).read()
s = re.sub(r"(?m)^gradient_color_\d+ = .*\n", "", s)
grad = "\n".join(f"gradient_color_{i} = '{c}'" for i, c in enumerate(cols, 1))
s = re.sub(r"(?m)^gradient_count = \d+$", lambda m: "gradient_count = 4\n" + grad, s, count=1)
s = re.sub(r"(?m)^gradient = 0$", "gradient = 1", s, count=1)
open(p, "w").write(s)
PY
    pkill -USR2 -x cava 2>/dev/null || true
  fi
  # Window borders and corners: hyprland.lua loads this file on every config reload; hyprctl eval applies it now
  local r=10; [ "$(cat "$RETRO_DIR/design" 2>/dev/null)" = retro ] && r=0   # sharp corners on the retro design
  local borders="general = { col = { active_border = 'rgb(${ACCENT#\#})', inactive_border = 'rgb(${BG2#\#})' } }, decoration = { rounding = $r, shadow = { color = 'rgb(${ACCENT#\#})', color_inactive = 'rgb(${BG2#\#})' } }"
  mkdir -p "$HYPR/generated"
  printf -- '-- Retro Orbit theme colors (written by retro-theme)\nhl.config({ %s })\n' "$borders" > "$HYPR/generated/colors.lua"
  command -v hyprctl >/dev/null 2>&1 && hyprctl eval "hl.config({ $borders })" >/dev/null 2>&1 || true
  swaync_cmd --reload-css
}

CFG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"

# swaync-client blocks (D-Bus tries to start swaync) when no swaync is running, e.g. setup.sh on a TTY
[ -n "${WAYLAND_DISPLAY:-}" ] || notify-send() { :; }   # no session (setup on a TTY): nothing to show it on
swaync_cmd() { pgrep -x swaync >/dev/null 2>&1 && timeout 3 swaync-client "$@" >/dev/null 2>&1; return 0; }

save_original() {  # save_original <file> <name>  — keep the first non-Retro version once
  local f="$1" dst="$RETRO_DIR/originals/$2"
  mkdir -p "$RETRO_DIR/originals"
  [ -e "$dst" ] || [ -e "$dst.none" ] && return 0
  if [ -f "$f" ] && ! grep -q 'Retro Orbit' "$f" 2>/dev/null; then cp -f "$f" "$dst"; else touch "$dst.none"; fi
}

apply_apps() {  # notifications, GTK and Qt colors (palette must be loaded); no password needed
  # notifications (swaync)
  if [ -d "$CFG_HOME/swaync" ]; then
    save_original "$CFG_HOME/swaync/style.css" swaync-style.css
    render swaync.css "$CFG_HOME/swaync/style.css"
  fi
  # notification icons (bin/osd.sh volume / brightness / mic): theme-coloured
  mkdir -p "$CFG_HOME/swaync/icons"
  if command -v rsvg-convert >/dev/null 2>&1; then
    python3 "$RETRO_DIR/lib/notify_icons.py" "$RETRO_DIR/themes/$THEME.palette" "$(design)" "$CFG_HOME/swaync/icons" 2>/dev/null || true
  fi
  # GTK 3 + 4 colors
  local v
  for v in gtk-3.0 gtk-4.0; do
    mkdir -p "$CFG_HOME/$v"
    save_original "$CFG_HOME/$v/gtk.css" "$v-gtk.css"
    render gtk.css "$CFG_HOME/$v/gtk.css"
  done
  # Qt colors (qt5ct / qt6ct)
  local q
  for q in qt5ct qt6ct; do
    mkdir -p "$CFG_HOME/$q/colors"
    render qtct-colors.conf "$CFG_HOME/$q/colors/RetroOrbit.conf"
    if [ -f "$CFG_HOME/$q/$q.conf" ]; then
      save_original "$CFG_HOME/$q/$q.conf" "$q.conf"
      sed -i -E "s|^color_scheme_path=.*|color_scheme_path=$CFG_HOME/$q/colors/RetroOrbit.conf|; s|^custom_palette=.*|custom_palette=true|" "$CFG_HOME/$q/$q.conf"
    fi
  done
  apply_extras
}

gs_get() { gsettings get org.gnome.desktop.interface "$1" 2>/dev/null | tr -d "'"; }

install_extras() {  # every theme's cursor + folder icons into ~/.local/share/icons
  local icons="${XDG_DATA_HOME:-$HOME/.local/share}/icons" d name orig
  mkdir -p "$icons" "$RETRO_DIR/originals"
  [ -d "$RETRO_DIR/extras" ] || return 0
  orig="$(cat "$RETRO_DIR/originals/icon-theme" 2>/dev/null)"
  if [ -z "$orig" ]; then
    orig="$(gs_get icon-theme)"; case "$orig" in Retro-*|"") orig="Papirus-Dark" ;; esac
    echo "$orig" > "$RETRO_DIR/originals/icon-theme"
  fi
  # already installed from these files? (install.sh and a design switch re-copy extras/, which makes them newer)
  local stamp="$icons/.retro-orbit-extras"
  if [ "$(cat "$stamp" 2>/dev/null)" = "$orig" ] && [ -z "$(find "$RETRO_DIR/extras/" -newer "$stamp" -print -quit)" ]; then
    return 0
  fi
  for d in "$RETRO_DIR"/extras/cursors/*-Cursor; do
    name="$(basename "$d")"
    rm -rf "${icons:?}/$name"; cp -r "$d" "$icons/$name"
    while read -r alias target; do
      [ -n "$alias" ] && ln -sfn "$target" "$icons/$name/cursors/$alias"
    done < "$d/aliases"
  done
  for d in "$RETRO_DIR"/extras/icons/*-Icons; do
    name="$(basename "$d")"
    rm -rf "${icons:?}/$name"; cp -r "$d" "$icons/$name"
    cat > "$icons/$name/index.theme" <<IDX
[Icon Theme]
Name=$name
Comment=Retro Orbit folders on top of $orig
Inherits=$orig,Papirus-Dark,Adwaita,hicolor
Directories=places/scalable

[places/scalable]
Size=64
MinSize=8
MaxSize=512
Type=Scalable
Context=Places
IDX
  done
  echo "$orig" > "$stamp"
}

apply_extras() {  # cursor, folder icons, sounds (palette must be loaded)
  install_extras
  # a Custom theme (--from-wallpaper) borrows the cursor and folder icons of the closest built-in theme
  local cur="${EXTRAS_FILE:-$FILE}-Cursor" ico="${EXTRAS_FILE:-$FILE}-Icons" v q s
  # cursor
  if command -v gsettings >/dev/null; then
    [ -s "$RETRO_DIR/originals/cursor-theme" ] || { c="$(gs_get cursor-theme)"; case "$c" in Retro-*|"") c="Bibata-Modern-Ice" ;; esac; echo "$c" > "$RETRO_DIR/originals/cursor-theme"; }
    gsettings set org.gnome.desktop.interface cursor-theme "$cur" 2>/dev/null || true
    gsettings set org.gnome.desktop.interface icon-theme "$ico" 2>/dev/null || true
  fi
  command -v hyprctl >/dev/null && hyprctl setcursor "$cur" 24 >/dev/null 2>&1 || true
  mkdir -p "$HOME/.icons/default"
  save_original "$HOME/.icons/default/index.theme" icons-default-index.theme
  printf '[Icon Theme]\nName=Default\nInherits=%s\n' "$cur" > "$HOME/.icons/default/index.theme"
  for v in gtk-3.0 gtk-4.0; do
    if [ -f "$CFG_HOME/$v/settings.ini" ]; then
      save_original "$CFG_HOME/$v/settings.ini" "$v-settings.ini"
      sed -i -E "s|^gtk-icon-theme-name=.*|gtk-icon-theme-name=$ico|; s|^gtk-cursor-theme-name=.*|gtk-cursor-theme-name=$cur|" "$CFG_HOME/$v/settings.ini"
    fi
  done
  for q in qt5ct qt6ct; do
    [ -f "$CFG_HOME/$q/$q.conf" ] && sed -i -E "s|^icon_theme=.*|icon_theme=$ico|" "$CFG_HOME/$q/$q.conf"
  done
  # sounds (bin/sound.sh plays ~/.config/hypr/sounds/*.ogg)
  mkdir -p "$HYPR/sounds"
  for s in volume screenshot error notification login; do
    save_original "$HYPR/sounds/$s.ogg" "sound-$s.ogg"
    cp -f "$RETRO_DIR/extras/sounds/$s.ogg" "$HYPR/sounds/$s.ogg" 2>/dev/null || true
  done
  # notification beep: a swaync script hook
  local sw="$CFG_HOME/swaync/config.json"
  if [ -f "$sw" ] && command -v python3 >/dev/null && ! grep -q 'retro-orbit-beep' "$sw"; then
    save_original "$sw" swaync-config.json
    python3 - "$sw" "$RETRO_DIR/extras/notify-sound.sh" <<'PY' && swaync_cmd -R
import json, sys
path, hook = sys.argv[1], sys.argv[2]
d = json.load(open(path))
d.setdefault("scripts", {})["retro-orbit-beep"] = {"exec": hook, "app-name": ".*"}
d["script-fail-notify"] = False
json.dump(d, open(path, "w"), indent=2)
PY
  fi
}

# App themes and the bar-layout helpers live in lib/ next to this script
RETRO_LIB="$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/lib"
[ -d "$RETRO_LIB" ] || RETRO_LIB="$RETRO_DIR/lib"
# shellcheck source=lib/apps.sh
source "$RETRO_LIB/apps.sh"
# shellcheck source=lib/layouts.sh
source "$RETRO_LIB/layouts.sh"

clock_time() {  # 12H/24H clocks: retro-theme --clock 12|24
  if [ "$(cat "$RETRO_DIR/clock" 2>/dev/null)" = 12 ]; then
    echo "%I:%M %p"
  else
    echo "%H:%M"
  fi
}

render() {  # render <template> <output>   (uses the palette variables currently loaded)
  local tpl="$RETRO_DIR/templates/$1" out="$2" script=""
  mkdir -p "${out%/*}"
  for k in NAME LABEL FILE MISSION BG BG2 FG ACCENT ON_ACCENT ACCENT2 WARN COOL MUTED BAR_BORDER LAUNCHER_BG LAUNCHER_FG INPUT_BG BAR_BG BAR_FG BAR_OUTLINE BAR_ACTIVE BAR_ACTIVE_FG BAR_DOT BAR_PILL BAR_PILL_FG STRIPE1 STRIPE2 STRIPE3 STRIPE4 MENU_SEL MENU_SEL_FG APP_SEL APP_SEL_FG CLOCK_TIME FONT; do
    script+="s|{{${k}}}|${!k:-}|g;"
  done
  for k in BG BG2 FG ACCENT ON_ACCENT ACCENT2 WARN COOL MUTED BAR_BG BAR_FG BAR_OUTLINE BAR_ACTIVE BAR_ACTIVE_FG BAR_DOT BAR_PILL BAR_PILL_FG STRIPE1 STRIPE2 STRIPE3 STRIPE4 MENU_SEL MENU_SEL_FG APP_SEL APP_SEL_FG; do
    local v="${!k:-#000000}" h rgb
    h="${v#\#}"; printf -v rgb '%d;%d;%d' "0x${h:0:2}" "0x${h:2:2}" "0x${h:4:2}"   # same as hex_rgb, without a subshell per color
    script+="s|{{${k}_HEX}}|$h|g;s|{{${k}_RGB}}|$rgb|g;s|{{${k}_RGBC}}|${rgb//;/,}|g;"
  done
  sed "$script" "$tpl" > "$out"
}

wall_for() {  # wall_for <theme> <FILE>: the wallpaper you picked for that theme (bin/wallpaper.sh), else its own
  if [ -f "$RETRO_DIR/wallpaper-$1.png" ]; then echo "$RETRO_DIR/wallpaper-$1.png"; else echo "$WALLDIR/$2.png"; fi
}
apply_font() {  # the terminal and rofi's base config aren't templates: set the font in place
  [ -f "$CFG_HOME/kitty/kitty.conf" ] && sed -i "s|^font_family .*|font_family      $FONT|" "$CFG_HOME/kitty/kitty.conf"
  [ -f "$HYPR/rofi/config.rasi" ] && sed -i -E "s|^(  font: \")[^\"]*( [0-9]+\";)|\1$FONT\2|" "$HYPR/rofi/config.rasi"
  return 0
}
browser_colors() {  # palette loaded; Chromium-family toolbars, once --browsers made the policy files yours
  local f
  for f in /etc/chromium/policies/managed/retro-orbit.json /etc/brave/policies/managed/retro-orbit.json /etc/opt/chrome/policies/managed/retro-orbit.json; do
    [ -w "$f" ] && printf '{\n  "BrowserThemeColor": "%s"\n}\n' "$BG" > "$f"
  done
  return 0
}
make_preview() {  # make_preview <theme> → a cached 400x249 card: wallpaper plus a strip of the theme's colors
  local t="$1" out="${XDG_CACHE_HOME:-$HOME/.cache}/retro-orbit/previews/$1.png" src
  src="$( (source "$RETRO_DIR/themes/$t.palette"; wall_for "$t" "$FILE") )"
  [ -f "$src" ] || src="$RETRO_DIR/wallpapers/$t.png"
  if [ ! -f "$out" ] || [ "$src" -nt "$out" ] || [ "$RETRO_DIR/themes/$t.palette" -nt "$out" ]; then
    mkdir -p "${out%/*}"
    ( source "$RETRO_DIR/themes/$t.palette"
      magick "$src" -resize 400x225^ -gravity center -extent 400x225 \
        \( -size 67x24 xc:"$BG" xc:"$ACCENT" xc:"$ACCENT2" xc:"$COOL" xc:"$STRIPE4" xc:"$FG" +append -resize 400x24! \) \
        -append "$out" 2>/dev/null )
  fi
  echo "$out"
}
set_wallpaper() {  # set_wallpaper <png> [transition]: awww (or swww) daemon + the copy hyprlock shows
  local wall="$1" www=""
  [ -f "$wall" ] || return 0
  cp -f "$wall" "$RETRO_DIR/current-wallpaper.png" 2>/dev/null || true
  if command -v awww >/dev/null 2>&1; then www=awww; elif command -v swww >/dev/null 2>&1; then www=swww; fi
  [ -n "$www" ] || return 0
  "$www" img "$wall" --transition-type "${2:-grow}" --transition-pos 0.85,0.9 --transition-duration 1.2 >/dev/null 2>&1 || true
}

WIDGET_KEYS="clock weather calendar telemetry proxmox orbit hermes"
widget_label() {
  case "$1" in clock) echo "Mission clock" ;; weather) echo "Weather" ;; calendar) echo "Calendar" ;;
    telemetry) echo "Telemetry" ;; proxmox) echo "Proxmox cluster" ;; orbit) echo "ISS orbit tracker" ;;
    hermes) echo "Hermes status" ;; *) return 1 ;; esac
}
widgets_start() {  # the supervisor (widgets/run.sh) restarts Quickshell whenever something kills it
  command -v qs >/dev/null 2>&1 || return 0
  setsid -f "$RETRO_DIR/widgets/run.sh" >/dev/null 2>&1
}
widgets_restart() {  # pick up changed .widgets-on/.blackout-on flags: the supervisor restarts qs (or exits if both are off)
  pkill -f 'qs -p .*retro-orbit/widgets' 2>/dev/null || true
  { [ -f "$RETRO_DIR/.widgets-on" ] || [ -f "$RETRO_DIR/.blackout-on" ]; } && widgets_start
  return 0
}
widgets_on() { touch "$RETRO_DIR/.widgets-on"; render_current_widgets_theme; widgets_restart; }
widgets_off() {
  rm -f "$RETRO_DIR/.widgets-on"; widgets_restart
  [ -x "$RETRO_DIR/widgets/bar.sh" ] && "$RETRO_DIR/widgets/bar.sh" shown   # never leave Waybar hidden
}
widget_toggle() {  # widget_toggle <key> — show or hide one card; the widgets watch this file
  local f="$RETRO_DIR/widgets-hidden"; touch "$f"
  if grep -qx "$1" "$f"; then grep -vx "$1" "$f" > "$f.tmp"; cat "$f.tmp" > "$f"; rm -f "$f.tmp"   # in place: keeps the file watch
  else echo "$1" >> "$f"; fi
}
pick_widgets() {  # rofi menu: all widgets on/off, then each card; reopens after every toggle
  local rofi_cfg=() menu choice k
  [ -f "$HYPR/rofi/config.rasi" ] && rofi_cfg=(-config "$HYPR/rofi/config.rasi")
  while :; do
    if [ -f "$RETRO_DIR/.widgets-on" ]; then menu="▦ Desktop widgets: on (turn all off)|__all"$'\n'
    else menu="▢ Desktop widgets: off (turn on)|__all"$'\n'; fi
    for k in $WIDGET_KEYS; do
      if grep -qx "$k" "$RETRO_DIR/widgets-hidden" 2>/dev/null; then menu+="✗ $(widget_label "$k"): hidden (show)|$k"$'\n'
      else menu+="✓ $(widget_label "$k"): shown (hide)|$k"$'\n'; fi
    done
    choice="$(printf '%s' "$menu" | cut -d'|' -f1 | rofi -dmenu -i -p "Widgets" "${rofi_cfg[@]}")" || return 0
    [ -z "$choice" ] && return 0
    k="$(printf '%s' "$menu" | grep -F "${choice}|" | head -n1 | cut -d'|' -f2)"
    if [ "$k" = __all ]; then
      if [ -f "$RETRO_DIR/.widgets-on" ]; then widgets_off; else widgets_on; fi
    elif [ -n "$k" ]; then widget_toggle "$k"; fi
  done
}

render_current_widgets_theme() {  # Theme.qml for the desktop widgets, from the current theme
  [ -d "$RETRO_DIR/widgets" ] || return 0
  ( THEME="$(cat "$STATE" 2>/dev/null || echo orbit)"; NAME="$THEME"
    source "$RETRO_DIR/themes/$THEME.palette" && render widgets-theme.qml "$RETRO_DIR/widgets/Theme.qml" )
}

render_theme_files() {  # every theme's waybar style, rofi, kitty, wallpaper and wlogout files
  local t
  for t in $(themes); do
    (
      NAME="$t"; source "$RETRO_DIR/themes/$t.palette"
      render waybar-style.css "$HYPR/waybar/style/$FILE.css"
      render rofi.rasi        "$HYPR/rofi/themes/$FILE.rasi"
      render kitty.conf       "$CFG_HOME/kitty/themes/$FILE.conf"
      render homarr.css       "$RETRO_DIR/homarr/$FILE.css"   # paste into Homarr → Custom CSS
      mkdir -p "$WALLDIR"
      cp -f "$RETRO_DIR/wallpapers/$t.png" "$WALLDIR/$FILE.png"
      if [ -d "$RETRO_DIR/wlogout/$FILE" ]; then
        mkdir -p "$WLOGOUT_THEMES"
        rm -rf "$WLOGOUT_THEMES/$FILE"
        cp -r "$RETRO_DIR/wlogout/$FILE" "$WLOGOUT_THEMES/"
      fi
    )
  done
  ( NAME=orbit; source "$RETRO_DIR/themes/orbit.palette"
    render waybar-layout.jsonc  "$HYPR/waybar/configs/TOP-Retro-Orbit"
    render waybar-islands.jsonc "$HYPR/waybar/configs/TOP-Retro-Islands"
    render waybar-patches.jsonc "$HYPR/waybar/configs/TOP-Retro-Patches"
    render waybar-split.jsonc   "$HYPR/waybar/configs/TOP-Retro-Split"
    render waybar-btop.jsonc    "$HYPR/waybar/configs/TOP-Retro-Btop"
    render waybar-panels.jsonc  "$HYPR/waybar/configs/TOP-Retro-Panels"
    local l; for l in Btop Panels; do   # bottom copies: same bar, docked at the screen's bottom edge
      sed -e 's/"position": "top"/"position": "bottom"/' -e 's/"margin-top"/"margin-bottom"/' \
        "$HYPR/waybar/configs/TOP-Retro-$l" > "$HYPR/waybar/configs/BOT-Retro-$l"
    done
    rm -f "$HYPR/waybar/configs/DUAL-Retro-Split" )   # old name
  [ -x "$RETRO_DIR/bar-autohide.sh" ] && "$RETRO_DIR/bar-autohide.sh" apply
}

swap_design_files() {  # swap_design_files <repo>: copy only the files the design changes, then re-apply
  # A full install.sh re-copies everything (1,300+ images); this takes about 2 s instead
  local src="$1" d
  for d in templates wlogout boot extras; do
    [ -d "$src/$d" ] && { rm -rf "$RETRO_DIR/$d"; cp -r "$src/$d" "$RETRO_DIR/"; }
  done
  cp "$src"/wallpapers/*.png "$RETRO_DIR/wallpapers/"
  [ "$(cat "$RETRO_DIR/design" 2>/dev/null)" = retro ] && cp -r "$src/variants/retro/." "$RETRO_DIR/"
  render_theme_files
  bash "$RETRO_DIR/retro-theme.sh" "$(cat "$STATE" 2>/dev/null || echo orbit)" >/dev/null
}

sounds_apply() {  # sounds_apply on|off — app event sounds (bin/sound.sh checks .sounds-off itself)
  local want="$1"
  if command -v gsettings >/dev/null 2>&1; then
    if [ "$want" = off ]; then gsettings set org.gnome.desktop.sound event-sounds false 2>/dev/null
    else gsettings set org.gnome.desktop.sound event-sounds true 2>/dev/null; fi
  fi
  return 0
}

obsidian_add() {  # obsidian_add <vault>: remember it, write the snippet, switch the snippet on (palette loaded)
  local v="$1" a
  [ -d "$v/.obsidian" ] || return 1
  grep -qxF "$v" "$RETRO_DIR/obsidian-vaults" 2>/dev/null || echo "$v" >> "$RETRO_DIR/obsidian-vaults"
  mkdir -p "$v/.obsidian/snippets"; render obsidian.css "$v/.obsidian/snippets/retro-orbit.css"
  a="$v/.obsidian/appearance.json"; [ -s "$a" ] || echo '{}' > "$a"
  jq '.enabledCssSnippets = (((.enabledCssSnippets // []) + ["retro-orbit"]) | unique)' "$a" > "$a.tmp" && mv "$a.tmp" "$a"
}
obsidian_vaults() { jq -r '.vaults[]?.path // empty' "$CFG_HOME/obsidian/obsidian.json" 2>/dev/null; }
obsidian_render() {  # write the snippet into each vault in obsidian-vaults; with --obsidian all, new vaults join too (palette loaded)
  local v
  if [ -f "$RETRO_DIR/.obsidian-all" ]; then
    while IFS= read -r v; do grep -qxF "$v" "$RETRO_DIR/obsidian-vaults" 2>/dev/null || obsidian_add "$v"; done < <(obsidian_vaults)
  fi
  [ -f "$RETRO_DIR/obsidian-vaults" ] || return 0
  while IFS= read -r v; do
    [ -d "$v/.obsidian" ] && render obsidian.css "$v/.obsidian/snippets/retro-orbit.css"
  done < "$RETRO_DIR/obsidian-vaults"
  return 0
}

grid_rows() {  # 3 rows of preview cards on screens at least 1050 px tall (logical), else 2
  local h; h="$(hyprctl -j monitors 2>/dev/null | jq -r '[.[] | select(.focused)][0] | (.height / .scale | floor)' 2>/dev/null)"
  [ "${h:-0}" -ge 1050 ] 2>/dev/null && echo 3 || echo 2
}
pick() {
  command -v rofi >/dev/null 2>&1 || { echo "Usage: retro-theme <$(themes | tr '\n' '|')>"; exit 1; }
  local current="" menu="" choice rofi_cfg=()
  [ -f "$STATE" ] && current="$(cat "$STATE")"
  [ -f "$HYPR/rofi/config.rasi" ] && rofi_cfg=(-config "$HYPR/rofi/config.rasi")
  local list=() rows="" i=0 sel=0
  for t in $(themes); do list+=("$t"); [ "$t" = "$current" ] && sel=$i; i=$((i + 1)); done
  if [ -f "$RETRO_DIR/.theme-previews" ] && command -v magick >/dev/null 2>&1; then
    # grid of preview cards (retro-theme --previews on): rofi shows each row's \0icon image
    choice="$(for t in "${list[@]}"; do printf '%s\0icon\x1f%s\n' "$(label_of "$t" | sed 's/ · .*//')" "$(make_preview "$t")"; done | rofi -dmenu -i -format i -show-icons -selected-row "$sel" -p "Theme" "${rofi_cfg[@]}" \
      -theme-str "window { width: 1180px; } listview { columns: 3; lines: $(grid_rows); spacing: 14px; flow: horizontal; } element { orientation: vertical; padding: 10px; } element-icon { size: $( [ "$(grid_rows)" = 3 ] && echo 230 || echo 190 )px; } element-text { horizontal-align: 0.5; }")" || exit 0
  else
    for t in "${list[@]}"; do rows+="$(label_of "$t")"$'\n'; done
    choice="$(printf '%s' "$rows" | rofi -dmenu -i -format i -selected-row "$sel" -p "Theme" "${rofi_cfg[@]}")" || exit 0
  fi
  [[ "$choice" =~ ^[0-9]+$ ]] || exit 0
  echo "${list[$choice]}"
}

case "${1:-}" in
  --help|-h) sed -n '3,/^set -uo/p' "$0" | sed '$d' | sed 's/^# \{0,1\}//'; exit 0 ;;
  --list)    for t in $(themes); do printf '%-12s %s\n' "$t" "$(label_of "$t")"; done; exit 0 ;;
  --render)  render_theme_files; echo "Theme files written"; exit 0 ;;
  --reapply) THEME="$(cat "$STATE" 2>/dev/null || echo orbit)" ;;
  --startup)
    # Run at login (bin/session-start.sh): wallpaper, palette, borders, cursor, widgets, chime
    [ -f "$STATE" ] || exit 0
    THEME="$(cat "$STATE")"; NAME="$THEME"
    [ -f "$RETRO_DIR/themes/$THEME.palette" ] || exit 0
    source "$RETRO_DIR/themes/$THEME.palette"
    set_wallpaper "$(wall_for "$THEME" "$FILE")" none
    apply_colors
    if [ -f "$RETRO_DIR/.widgets-on" ] || [ -f "$RETRO_DIR/.blackout-on" ]; then
      render widgets-theme.qml "$RETRO_DIR/widgets/Theme.qml"
      widgets_start
    fi
    if [ ! -f "$RETRO_DIR/.apps-skip" ]; then
      command -v hyprctl >/dev/null && hyprctl setcursor "${EXTRAS_FILE:-$FILE}-Cursor" 24 >/dev/null 2>&1
      mark="${XDG_RUNTIME_DIR:-/tmp}/retro-orbit-login-chime"
      if [ ! -e "$mark" ]; then touch "$mark"; "$RETRO_DIR/bin/sound.sh" login; fi
    fi
    exit 0 ;;
  --login)
    THEME="$(cat "$STATE" 2>/dev/null || echo orbit)"; NAME="$THEME"; source "$RETRO_DIR/themes/$THEME.palette"
    render_theme_files
    echo "Updating the login screen (SDDM) — this needs your password."
    apply_login setup && echo "Login screen set to $LABEL. From now on it follows your theme switches (no password needed)."
    exit $? ;;
  --boot)
    # retro-theme --boot [grub,splash,logo]  — which boot pieces; default: the ones picked last time (or all)
    parts="${2:-$(cat "$RETRO_DIR/boot-parts" 2>/dev/null || echo grub,splash,logo)}"
    parts="$(echo "$parts" | tr -cd 'a-z,')"
    case ",$parts," in *,grub,*|*,splash,*|*,logo,*) ;; *) echo "usage: retro-theme --boot [grub,splash,logo]"; exit 1 ;; esac
    THEME="$(cat "$STATE" 2>/dev/null || echo orbit)"; NAME="$THEME"; source "$RETRO_DIR/themes/$THEME.palette"
    render_theme_files
    render grub-theme.txt "$RETRO_DIR/grub-theme.txt"
    echo "Theming the boot screens ($parts) — this needs your password and takes a minute."
    if sudo bash "$RETRO_DIR/boot-apply.sh" apply "$RETRO_DIR" "$FILE" "$RETRO_DIR/grub-theme.txt" "$parts" \
       && sudo bash "$RETRO_DIR/boot-apply.sh" install-sync "$RETRO_DIR" "$(id -un)" "$THEME" "$parts"; then
      sudo systemctl start --no-block retro-orbit-boot.service 2>/dev/null || true
      echo "$parts" > "$RETRO_DIR/boot-parts"
      touch "$RETRO_DIR/.boot-enabled"
      echo orbit > "$RETRO_DIR/.boot-badge"
      echo "Boot screens done. You'll see them at the next reboot."
    else
      exit 1
    fi
    exit 0 ;;
  --restore-boot)
    sudo bash "$RETRO_DIR/boot-apply.sh" restore "$RETRO_DIR" && rm -f "$RETRO_DIR/.boot-enabled" "$RETRO_DIR/boot-parts" || exit 1
    # restore puts back the pre-boot-theme presets/HOOKS, which drops the snapshot boot support; re-add it
    [ -f "$RETRO_DIR/.snapshots-enabled" ] && sudo bash "$RETRO_DIR/snapshots-apply.sh" apply
    exit 0 ;;
  --snapshots)
    echo "Setting up system snapshots (snapper + GRUB menu) — this needs your password."
    sudo bash "$RETRO_DIR/snapshots-apply.sh" apply && touch "$RETRO_DIR/.snapshots-enabled"
    exit $? ;;
  --apps)
    THEME="$(cat "$STATE" 2>/dev/null || echo orbit)"; NAME="$THEME"; source "$RETRO_DIR/themes/$THEME.palette"
    if [ ! -d /usr/share/themes/adw-gtk3-dark ]; then
      echo "Installing the adw-gtk3 GTK theme (needs your password)…"
      sudo pacman -S --needed --noconfirm adw-gtk-theme \
        || { command -v paru >/dev/null && paru -S --needed --noconfirm adw-gtk3; } \
        || { command -v yay >/dev/null && yay -S --needed --noconfirm adw-gtk3; } \
        || echo "Couldn't install adw-gtk3 — GTK 4 apps will still get the colors"
    fi
    mkdir -p "$RETRO_DIR/originals"
    if command -v gsettings >/dev/null; then
      [ -e "$RETRO_DIR/originals/gtk-theme" ] || gsettings get org.gnome.desktop.interface gtk-theme > "$RETRO_DIR/originals/gtk-theme" 2>/dev/null || true
      [ -e "$RETRO_DIR/originals/color-scheme" ] || gsettings get org.gnome.desktop.interface color-scheme > "$RETRO_DIR/originals/color-scheme" 2>/dev/null || true
      [ -d /usr/share/themes/adw-gtk3-dark ] && gsettings set org.gnome.desktop.interface gtk-theme 'adw-gtk3-dark'
      gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark' 2>/dev/null || true
    fi
    for v in gtk-3.0 gtk-4.0; do
      ini="$CFG_HOME/$v/settings.ini"
      if [ -f "$ini" ] && [ -d /usr/share/themes/adw-gtk3-dark ]; then
        save_original "$ini" "$v-settings.ini"
        sed -i -E 's|^gtk-theme-name=.*|gtk-theme-name=adw-gtk3-dark|; s|^gtk-application-prefer-dark-theme=.*|gtk-application-prefer-dark-theme=1|' "$ini"
      fi
    done
    # Qt apps read the qt5ct/qt6ct colors only when this is set (hyprland.lua loads generated/env.lua)
    if [ ! -f "$HYPR/generated/env.lua" ]; then
      mkdir -p "$HYPR/generated"
      printf -- '-- written by retro-theme --apps\nhl.env("QT_QPA_PLATFORMTHEME", "qt6ct")\n' > "$HYPR/generated/env.lua"
      QT_NOTE=" Log out and back in once so Qt apps pick up their colors."
    fi
    rm -f "$RETRO_DIR/.apps-skip"
    apply_apps
    touch "$RETRO_DIR/.apps-enabled"
    echo "Apps set to $LABEL. Reopen open apps to see the new colors.${QT_NOTE:-}"
    exit 0 ;;
  --restore-apps)
    O="$RETRO_DIR/originals"
    put_back() { if [ -f "$O/$2" ]; then cp -f "$O/$2" "$1"; elif [ -e "$O/$2.none" ]; then rm -f "$1"; fi; }
    put_back "$CFG_HOME/swaync/style.css" swaync-style.css
    [ -d "$O/swaync-icons" ] && cp -f "$O/swaync-icons/"* "$CFG_HOME/swaync/icons/"
    put_back "$CFG_HOME/gtk-3.0/gtk.css" gtk-3.0-gtk.css
    put_back "$CFG_HOME/gtk-4.0/gtk.css" gtk-4.0-gtk.css
    put_back "$CFG_HOME/gtk-3.0/settings.ini" gtk-3.0-settings.ini
    put_back "$CFG_HOME/gtk-4.0/settings.ini" gtk-4.0-settings.ini
    put_back "$CFG_HOME/qt5ct/qt5ct.conf" qt5ct.conf
    put_back "$CFG_HOME/qt6ct/qt6ct.conf" qt6ct.conf
    rm -f "$HYPR/generated/env.lua"
    put_back "$CFG_HOME/swaync/config.json" swaync-config.json
    put_back "$HOME/.icons/default/index.theme" icons-default-index.theme
    for snd in volume screenshot error notification login; do put_back "$HYPR/sounds/$snd.ogg" "sound-$snd.ogg"; done
    if command -v gsettings >/dev/null; then
      [ -s "$O/icon-theme" ] && gsettings set org.gnome.desktop.interface icon-theme "$(cat "$O/icon-theme")"
      [ -s "$O/cursor-theme" ] && gsettings set org.gnome.desktop.interface cursor-theme "$(cat "$O/cursor-theme")"
    fi
    [ -s "$O/cursor-theme" ] && command -v hyprctl >/dev/null && hyprctl setcursor "$(cat "$O/cursor-theme")" 24 >/dev/null 2>&1
    if command -v gsettings >/dev/null; then
      [ -s "$O/gtk-theme" ] && gsettings set org.gnome.desktop.interface gtk-theme "$(tr -d "'" < "$O/gtk-theme")"
      [ -s "$O/color-scheme" ] && gsettings set org.gnome.desktop.interface color-scheme "$(tr -d "'" < "$O/color-scheme")"
    fi
    rm -f "$RETRO_DIR/.apps-enabled"
    touch "$RETRO_DIR/.apps-skip"
    swaync_cmd -R; swaync_cmd --reload-css
    echo "Original notification, GTK, Qt, cursor, icon and sound settings restored"
    exit 0 ;;
  --restore-login)
    dir="$(sddm_dir)" || { echo "SDDM theme simple_sddm_2 not found"; exit 1; }
    if [ -f "$dir/theme.conf.orig" ] || [ -f "$dir/theme.conf.kooldots" ]; then
      sudo bash -c '
        d="$1"; s=orig; [ -f "$d/theme.conf.orig" ] || s=kooldots
        rm -f "$d/theme.conf"; cp -f "$d/theme.conf.$s" "$d/theme.conf"
        for b in default default.jpg default.png; do
          if [ -f "$d/Backgrounds/$b.$s" ]; then rm -f "$d/Backgrounds/$b"; cp -f "$d/Backgrounds/$b.$s" "$d/Backgrounds/$b"; fi
        done
        rm -rf /var/lib/retro-orbit/sddm
        exit 0' _ "$dir" \
        && rm -f "$RETRO_DIR/.login-enabled" && echo "Original login screen restored"
    else
      echo "No saved original login screen found"
    fi
    exit 0 ;;
  --restore-lock)
    LOCK_ORIG="$RETRO_DIR/hyprlock.conf.orig"; [ -f "$LOCK_ORIG" ] || LOCK_ORIG="$RETRO_DIR/hyprlock.conf.kooldots"
    if [ -f "$LOCK_ORIG" ]; then
      cp -f "$LOCK_ORIG" "$HYPR/hyprlock.conf"; echo "Original lock screen restored"
    else
      echo "No saved original lock screen found"
    fi
    exit 0 ;;
  --live)
    [ -x "$RETRO_DIR/live-wallpaper.sh" ] || { echo "Live wallpaper not installed — run the setup command again."; exit 1; }
    exec "$RETRO_DIR/live-wallpaper.sh" "${2:-toggle}" ;;
  --fuel)
    [ -x "$RETRO_DIR/fuel-alerts.sh" ] || { echo "Fuel alerts not installed — run the setup command again."; exit 1; }
    exec "$RETRO_DIR/fuel-alerts.sh" "${2:-status}" ;;
  --spotify)
    THEME="$(cat "$STATE" 2>/dev/null || echo orbit)"; NAME="$THEME"; source "$RETRO_DIR/themes/$THEME.palette"
    command -v spicetify >/dev/null 2>&1 || { echo "Spotify theming uses Spicetify. Install it first:  curl -fsSL https://raw.githubusercontent.com/spicetify/cli/main/install.sh | sh"; exit 1; }
    spicetify >/dev/null 2>&1 || true                       # creates the config on first run
    LAUNCHER="$HOME/.local/share/spotify-launcher/install/usr/share/spotify"
    if [ -d "$LAUNCHER" ]; then
      spicetify -q config spotify_path "$LAUNCHER"
    elif [ -d /opt/spotify ] && [ ! -w /opt/spotify ]; then
      echo "Spotify (AUR) lives in /opt/spotify — Spicetify needs write access there (asks for your password)."
      sudo chmod a+wr /opt/spotify && sudo chmod a+wr /opt/spotify/Apps -R || exit 1
    elif [ ! -d /opt/spotify ]; then
      echo "Couldn't find the Spotify desktop app. Install it first:  sudo pacman -S spotify-launcher"
      echo "(then open Spotify once and log in, and run this again)"; exit 1
    fi
    old="$(spicetify -q config current_theme 2>/dev/null | tail -n1)"
    [ -n "$old" ] && [ "$old" != "RetroOrbit" ] && [ ! -f "$RETRO_DIR/spicetify-theme.before" ] && echo "$old" > "$RETRO_DIR/spicetify-theme.before"
    write_spicetify_theme
    spicetify -q config current_theme RetroOrbit color_scheme "$NAME" inject_css 1 replace_colors 1 inject_theme_js 1
    spicetify -q backup >/dev/null 2>&1 || true            # fails harmlessly if a backup exists
    if spicetify -q apply; then
      cksum < "$RETRO_DIR/extras/spicetify/theme.js" | cut -d' ' -f1 > "$RETRO_DIR/.spotify-js-version"
      touch "$RETRO_DIR/.spotify-enabled"
      write_spotify_live || echo "(Couldn't write the live colors file — theme switches will apply the next time Spotify starts.)"
      echo "Spotify themed ($LABEL). From now on it follows your theme switches."
    else
      echo "Spicetify couldn't patch Spotify — open Spotify once, close it, and run: retro-theme --spotify"; exit 1
    fi
    exit 0 ;;
  --restore-spotify)
    rm -f "$RETRO_DIR/.spotify-enabled"
    if command -v spicetify >/dev/null 2>&1; then
      if [ -f "$RETRO_DIR/spicetify-theme.before" ]; then
        spicetify -q config current_theme "$(cat "$RETRO_DIR/spicetify-theme.before")" && spicetify -q apply
        rm -f "$RETRO_DIR/spicetify-theme.before"
      else
        spicetify -q restore
      fi
    fi
    echo "Spotify is back to its previous look."; exit 0 ;;
  --discord)
    rm -f "$RETRO_DIR/.discord-skip"
    for d in $(discord_dirs); do rm -f "$d/themes/.retro-orbit-enabled"; done
    [ -n "$(discord_dirs)" ] || { echo "No Vencord or Vesktop settings found. Open Discord (with Vencord installed) once, quit it, and run this again."; exit 1; }
    THEME="$(cat "$STATE" 2>/dev/null || echo orbit)" ;;
  --restore-discord)
    for d in $(discord_dirs); do
      rm -f "$d/themes/retro-orbit.theme.css" "$d/themes/.retro-orbit-enabled"
      [ -f "$d/settings/settings.json" ] && python3 - "$d/settings/settings.json" <<'PY'
import json, sys
p = sys.argv[1]; d = json.load(open(p))
d["enabledThemes"] = [t for t in d.get("enabledThemes", []) if t != "retro-orbit.theme.css"]
json.dump(d, open(p, "w"), indent=4)
PY
    done
    touch "$RETRO_DIR/.discord-skip"
    echo "Retro Orbit Discord theme removed (restart Discord if it's open)."; exit 0 ;;
  --font)
    want="${2:-}"
    if [ -z "$want" ]; then
      command -v rofi >/dev/null 2>&1 || { echo "usage: retro-theme --font '<font family>'"; exit 1; }
      fonts="$(fc-list : family | tr ',' '\n' | grep -E 'Nerd Font$' | sort -u)"
      [ -n "$fonts" ] || { echo "No Nerd Fonts found (install one, e.g. sudo pacman -S ttf-iosevka-nerd)"; exit 1; }
      rc=(); [ -f "$HYPR/rofi/config.rasi" ] && rc=(-config "$HYPR/rofi/config.rasi")
      want="$(printf '%s\n' "$fonts" | rofi -dmenu -i -p "Font (now: $FONT)" -l "$(printf '%s\n' "$fonts" | wc -l | awk '{print ($1>12)?12:$1}')" "${rc[@]}")" || exit 0
      [ -n "$want" ] || exit 0
    fi
    fc-list "$want" family | grep -q . || { echo "Font not installed: $want"; exit 1; }
    printf '%s\n' "$want" > "$RETRO_DIR/font"
    "$0" --reapply >/dev/null 2>&1
    MSG="Font: $want (open terminals change on their next window)."
    command -v notify-send >/dev/null 2>&1 && notify-send -a "Retro Orbit" "Retro Orbit" "$MSG" || true
    echo "$MSG"; exit 0 ;;
  --previews)
    case "${2:-toggle}" in
      on) touch "$RETRO_DIR/.theme-previews"; echo "Theme picker: preview grid." ;;
      off) rm -f "$RETRO_DIR/.theme-previews"; echo "Theme picker: plain list." ;;
      toggle) if [ -f "$RETRO_DIR/.theme-previews" ]; then exec "$0" --previews off; else exec "$0" --previews on; fi ;;
      *) echo "usage: retro-theme --previews on|off"; exit 1 ;;
    esac; exit 0 ;;
  --from-wallpaper)
    img="${2:-$RETRO_DIR/current-wallpaper.png}"
    [ -f "$img" ] || { echo "No such image: $img"; exit 1; }
    mkdir -p "$RETRO_DIR/custom"
    magick "${img}[0]" -resize '3840x2160>' "$RETRO_DIR/custom/wallpaper.png" 2>/dev/null || { echo "Couldn't read that image."; exit 1; }
    python3 "$RETRO_LIB/wallcolors.py" "$RETRO_DIR/custom/wallpaper.png" "$RETRO_DIR/custom/custom.palette" "$RETRO_DIR/themes" \
      || { echo "Couldn't get colors from that image."; exit 1; }
    cp -f "$RETRO_DIR/custom/custom.palette" "$RETRO_DIR/themes/custom.palette"
    cp -f "$RETRO_DIR/custom/wallpaper.png" "$RETRO_DIR/wallpapers/custom.png"
    rm -f "$RETRO_DIR/wallpaper-custom.png"
    render_theme_files
    exec "$0" custom ;;
  --browsers)
    # Chromium-family browsers read a managed policy file; it's made yours once, so theme switches need no password
    dirs=()
    command -v chromium >/dev/null 2>&1 && dirs+=(/etc/chromium/policies/managed)
    command -v brave >/dev/null 2>&1 && dirs+=(/etc/brave/policies/managed)
    { command -v google-chrome-stable >/dev/null 2>&1 || command -v google-chrome >/dev/null 2>&1; } && dirs+=(/etc/opt/chrome/policies/managed)
    if [ "${2:-}" = off ]; then
      sudo rm -f /etc/chromium/policies/managed/retro-orbit.json /etc/brave/policies/managed/retro-orbit.json /etc/opt/chrome/policies/managed/retro-orbit.json
      echo "Browser colors removed (restart the browser)."; exit 0
    fi
    [ ${#dirs[@]} -gt 0 ] || { echo "No Chromium, Brave or Chrome found."; exit 1; }
    for d in "${dirs[@]}"; do
      sudo install -d -m 755 "$d" && sudo install -m 644 -o "$(id -un)" /dev/null "$d/retro-orbit.json" || exit 1
    done
    THEME="$(cat "$STATE" 2>/dev/null || echo orbit)"; source "$RETRO_DIR/themes/$THEME.palette"; browser_colors
    echo "Browser toolbars follow your theme (restart the browser to see it; it may say 'managed by your organization')."; exit 0 ;;
  --millennium)
    millennium_install || exit 1
    echo "Millennium installed. Theme Steam with:  retro-theme --steam"; exit 0 ;;
  --steam)
    rm -f "$RETRO_DIR/.steam-skip"
    THEME="$(cat "$STATE" 2>/dev/null || echo orbit)"; NAME="$THEME"; source "$RETRO_DIR/themes/$THEME.palette"
    [ -n "$(steam_dirs)" ] || { echo "Couldn't find Steam. Install it (sudo pacman -S steam), open it once, then run this again."; exit 1; }
    write_steam_theme
    if ! millennium_installed; then
      echo "Steam theme written. It needs Millennium to show up — install it with:"
      echo "  retro-theme --millennium   (asks for your password)"
      echo "then run  retro-theme --steam  again."; exit 0
    fi
    touch "$RETRO_DIR/.steam-enabled"
    millennium_link   # installed before Steam's first run, Millennium isn't linked into Steam yet
    if steam_activate; then
      echo "Steam theme: Retro Orbit is on. Open Steam to see it."
    else
      echo "Steam theme written. Steam is open, so turn it on yourself once: Steam Settings → Millennium → Themes → Retro Orbit."
      echo "(Or close Steam and run  retro-theme --steam  again.)"
    fi
    exit 0 ;;
  --restore-steam)
    if steam_running; then
      echo "Close Steam first (Steam → Exit), then run  retro-theme --restore-steam  again."; exit 1
    fi
    if [ -f "$MILLENNIUM_CFG" ] && command -v python3 >/dev/null 2>&1; then
      python3 - "$MILLENNIUM_CFG" "$(cat "$RETRO_DIR/steam-theme.before" 2>/dev/null || echo default)" "$STEAM_THEME" <<'STEAMPY'
import json, sys
p, old, name = sys.argv[1:4]
d = json.load(open(p)); t = d.setdefault("themes", {})
if t.get("activeTheme") == name: t["activeTheme"] = old
json.dump(d, open(p, "w"), indent=4)
STEAMPY
    fi
    for d in $(steam_dirs); do rm -rf "$d/millennium/themes/$STEAM_THEME" "$d/steamui/skins/$STEAM_THEME"; done
    rm -f "$RETRO_DIR/.steam-enabled" "$RETRO_DIR/steam-theme.before"; touch "$RETRO_DIR/.steam-skip"
    echo "Retro Orbit Steam theme removed; Steam is back to its previous theme."; exit 0 ;;
  --design)
    # retro = btop / ASCII-art look (variants/retro/, laid over the new age files on install); new age = the original
    cur="$(cat "$RETRO_DIR/design" 2>/dev/null || echo new-age)"
    want="$(printf '%s' "${2:-}" | tr 'A-Z_ ' 'a-z--')"
    case "$want" in
      "") echo "Current design: $cur"; exit 0 ;;
      toggle) if [ "$cur" = retro ]; then want=new-age; else want=retro; fi ;;
      retro|new-age) ;;
      newage) want=new-age ;;
      *) echo "usage: retro-theme --design retro|new-age|toggle"; exit 1 ;;
    esac
    SRC="${RETRO_SRC:-$HOME/.local/share/retro-orbit}"
    [ -f "$SRC/install.sh" ] || { echo "Retro Orbit's files aren't in $SRC — run the setup command once first."; exit 1; }
    [ "$want" = new-age ] || [ -d "$SRC/variants/retro" ] || { echo "No retro design files in $SRC/variants/retro — update the repo first."; exit 1; }
    echo "$want" > "$RETRO_DIR/design"
    echo "Switching to the ${want/-/ } design…"
    swap_design_files "$SRC" || exit 1
    command -v notify-send >/dev/null 2>&1 && notify-send "Retro Orbit" "Design: ${want/-/ }" 2>/dev/null
    echo "Done — wallpapers, menus, lock, login and logout screens now use the ${want/-/ } design."
    # boot screens follow in the background (boot-sync.sh holds both designs); older setups need --boot once
    if [ -f "$RETRO_DIR/.boot-enabled" ] && [ ! -d /usr/local/share/retro-orbit/design ]; then
      echo "Run 'retro-theme --boot' once so the boot screens follow design switches too."
    fi
    exit 0 ;;
  --autohide)
    case "${2:-toggle}" in on|off|toggle|status) exec "$RETRO_DIR/bar-autohide.sh" "${2:-toggle}" ;;
      *) echo "usage: retro-theme --autohide on|off|toggle|status"; exit 1 ;; esac ;;
  --clock)
    case "${2:-}" in 12|24) echo "$2" > "$RETRO_DIR/clock" ;; *) echo "usage: retro-theme --clock 12|24"; exit 1 ;; esac
    THEME="$(cat "$STATE" 2>/dev/null || echo orbit)"; NAME="$THEME"; source "$RETRO_DIR/themes/$THEME.palette"
    CLOCK_TIME="$(clock_time)"
    render waybar-modules.jsonc "$HYPR/waybar/ModulesRetro"
    "$RETRO_DIR/bin/refresh.sh" bar
    echo "Clocks: $2-hour"; exit 0 ;;
  --layout)
    if [ -n "${2:-}" ]; then
      case "$2" in
        classic|orbit) set_layout TOP-Retro-Orbit ;; islands) set_layout TOP-Retro-Islands ;;
        patches) set_layout TOP-Retro-Patches ;; split) set_layout TOP-Retro-Split ;;
        btop) set_layout TOP-Retro-Btop ;; panels) set_layout TOP-Retro-Panels ;;
        btop-bottom) set_layout BOT-Retro-Btop ;; panels-bottom) set_layout BOT-Retro-Panels ;;
        *) echo "usage: retro-theme --layout [classic|islands|patches|split] (new age) or [btop|panels|btop-bottom|panels-bottom] (retro)"; exit 1 ;;
      esac
    else
      pick_layout
    fi
    exit 0 ;;
  --widgets)
    case "${2:-menu}" in
      menu) pick_widgets; exit 0 ;;
      on)  widgets_on; MSG="Desktop widgets on (they start at login too). Pick cards with 'retro-theme --widgets'." ;;
      off) widgets_off; MSG="Desktop widgets off." ;;
      reset) rm -f "$RETRO_DIR/widgets-layout.json"
           pkill -f 'qs -p .*retro-orbit/widgets' 2>/dev/null || true   # the supervisor starts it again
           MSG="Desktop widgets back in their default spots." ;;
      show|hide)
           widget_label "${3:-}" >/dev/null || { echo "usage: retro-theme --widgets $2 <$(echo $WIDGET_KEYS | tr ' ' '|')>"; exit 1; }
           if [ "$2" = show ] && grep -qx "$3" "$RETRO_DIR/widgets-hidden" 2>/dev/null; then widget_toggle "$3"; fi
           if [ "$2" = hide ] && ! grep -qx "$3" "$RETRO_DIR/widgets-hidden" 2>/dev/null; then widget_toggle "$3"; fi
           MSG="$(widget_label "$3"): ${2/show/shown}"; MSG="${MSG/hide/hidden}" ;;
      *) echo "usage: retro-theme --widgets [on|off|reset|show <card>|hide <card>]   (no option: menu)"; exit 1 ;;
    esac
    echo "$MSG"; exit 0 ;;
  --blackout)
    # The wallpaper fades to black on any monitor whose workspace has windows (runs in the widgets' Quickshell)
    case "${2:-toggle}" in
      toggle) if [ -f "$RETRO_DIR/.blackout-on" ]; then set -- "$1" off; else set -- "$1" on; fi ;;
    esac
    case "$2" in
      on)  command -v qs >/dev/null 2>&1 || { echo "Needs quickshell: sudo pacman -S quickshell"; exit 1; }
           touch "$RETRO_DIR/.blackout-on"; render_current_widgets_theme; widgets_restart
           MSG="Black background behind windows: on." ;;
      off) rm -f "$RETRO_DIR/.blackout-on"; widgets_restart; MSG="Black background behind windows: off." ;;
      *) echo "usage: retro-theme --blackout [on|off|toggle]"; exit 1 ;;
    esac
    command -v notify-send >/dev/null 2>&1 && notify-send -a "Retro Orbit" "Retro Orbit" "$MSG" || true
    echo "$MSG"; exit 0 ;;
  --calendar)
    # The private iCal link (Google Calendar: Settings > your calendar > Secret address in iCal format).
    # Kept only in ~/.config/retro-orbit/calendar.url, readable by you alone.
    [ -n "${2:-}" ] || { echo "usage: retro-theme --calendar <iCal link>   (or --calendar off)"; exit 1; }
    if [ "$2" = off ]; then rm -f "$RETRO_DIR/calendar.url"; echo "Calendar link removed."; exit 0; fi
    ( umask 077; printf '%s\n' "$2" > "$RETRO_DIR/calendar.url" )
    pkill -f 'qs -p .*retro-orbit/widgets' 2>/dev/null || true   # the supervisor starts it again
    echo "Calendar linked. The widget refreshes every 10 minutes."; exit 0 ;;
  --sounds)
    mode="${2:-toggle}"
    if [ "$mode" = toggle ]; then if [ -f "$RETRO_DIR/.sounds-off" ]; then mode=on; else mode=off; fi; fi
    case "$mode" in
      off) sounds_apply off; touch "$RETRO_DIR/.sounds-off"; MSG="Sound effects off (fuel alerts still sound)." ;;
      on)  sounds_apply on;  rm -f "$RETRO_DIR/.sounds-off"; MSG="Sound effects on." ;;
      *) echo "usage: retro-theme --sounds on|off|toggle"; exit 1 ;;
    esac
    command -v notify-send >/dev/null 2>&1 && notify-send -a "Retro Orbit" "Retro Orbit" "$MSG" || true
    echo "$MSG"; exit 0 ;;
  --obsidian)
    THEME="$(cat "$STATE" 2>/dev/null || echo orbit)"; NAME="$THEME"; source "$RETRO_DIR/themes/$THEME.palette"
    case "${2:-}" in
      "") echo "usage: retro-theme --obsidian <vault folder>|all|off"; cat "$RETRO_DIR/obsidian-vaults" 2>/dev/null; exit 1 ;;
      all)   # every vault Obsidian knows, now and later (each theme switch picks up new ones)
        touch "$RETRO_DIR/.obsidian-all"; n=0
        while IFS= read -r v; do obsidian_add "$v" && n=$((n + 1)); done < <(obsidian_vaults)
        echo "Obsidian theme on for $n vault(s); new vaults join at the next theme switch."
        [ "$n" -gt 0 ] || exit 1 ;;
      off)
        while IFS= read -r v; do
          rm -f "$v/.obsidian/snippets/retro-orbit.css"
          a="$v/.obsidian/appearance.json"
          [ -f "$a" ] && jq '.enabledCssSnippets = ((.enabledCssSnippets // []) - ["retro-orbit"])' "$a" > "$a.tmp" && mv "$a.tmp" "$a"
          echo "Obsidian theme removed from $v"
        done < <(cat "$RETRO_DIR/obsidian-vaults" 2>/dev/null)
        rm -f "$RETRO_DIR/obsidian-vaults" "$RETRO_DIR/.obsidian-all" ;;
      *)
        v="$(realpath -m "$2")"
        [ -d "$v/.obsidian" ] || { echo "Not an Obsidian vault (no .obsidian folder): $v"; exit 1; }
        obsidian_add "$v"
        echo "Obsidian theme on for $v (if Obsidian is open and doesn't show it: Settings → Appearance → CSS snippets → retro-orbit)" ;;
    esac
    exit 0 ;;
  --opacity)
    OPA="$HYPR/generated/opacity.lua"; KCONF="$CFG_HOME/kitty/kitty.conf"
    case "${2:-solid}" in
      solid|100|on)
        mkdir -p "$HYPR/generated"
        printf -- '-- written by retro-theme --opacity solid (undo: retro-theme --opacity default)\nhl.config({ decoration = { active_opacity = 1.0, inactive_opacity = 1.0 } })\nhl.window_rule({ name = "retro-orbit-solid-windows", match = { class = ".*" }, opacity = "1.0 1.0" })\n' > "$OPA"
        [ -f "$KCONF" ] && sed -i -E 's/^([[:space:]]*background_opacity[[:space:]]+)[0-9.]+/\11.0/' "$KCONF"
        MSG="Windows are now 100% opaque (focused and unfocused)." ;;
      default|off|restore)
        rm -f "$OPA"
        [ -f "$KCONF" ] && sed -i -E 's/^([[:space:]]*background_opacity[[:space:]]+)[0-9.]+/\10.92/' "$KCONF"
        MSG="Unfocused windows are slightly see-through again." ;;
      *) echo "usage: retro-theme --opacity solid|default"; exit 1 ;;
    esac
    command -v hyprctl >/dev/null 2>&1 && hyprctl reload >/dev/null 2>&1 || true
    for pid in $(pidof kitty 2>/dev/null); do kill -SIGUSR1 "$pid" 2>/dev/null || true; done
    echo "$MSG"; exit 0 ;;
  --animations)
    PRESET="$RETRO_DIR/animations/Retro Orbit - Docking.lua"
    [ -f "$PRESET" ] || { echo "Animation preset missing — run the setup command again."; exit 1; }
    mkdir -p "$HYPR/generated"
    cp -f "$PRESET" "$HYPR/generated/animations.lua"
    command -v hyprctl >/dev/null 2>&1 && hyprctl reload >/dev/null 2>&1 || true
    echo "Window animations: Retro Orbit - Docking"
    exit 0 ;;
  --restore-animations)
    rm -f "$HYPR/generated/animations.lua"
    command -v hyprctl >/dev/null 2>&1 && hyprctl reload >/dev/null 2>&1 || true
    echo "Window animations: back to the plain defaults."
    exit 0 ;;
  "")        THEME="$(pick)"; [ -z "$THEME" ] && exit 0 ;;
  *)         THEME="$1" ;;
esac

PALETTE="$RETRO_DIR/themes/$THEME.palette"
[ -f "$PALETTE" ] || { echo "Unknown theme '$THEME'. Themes: $(themes | tr '\n' ' ')"; exit 1; }

render_theme_files
NAME="$THEME"; source "$PALETTE"

# ---- Waybar ----
# Base modules (audio, tray, workspaces, …) and the modules shared by every Retro layout
CLOCK_TIME="$(clock_time)"
render waybar-base.jsonc "$HYPR/waybar/ModulesBase"
render waybar-modules.jsonc "$HYPR/waybar/ModulesRetro"
[ -f "$HYPR/waybar/UserModules" ] || printf '// your own Waybar modules\n{}\n' > "$HYPR/waybar/UserModules"
# Keep whichever Retro layout you picked (SUPER+ALT+B / ◐ → Bar layout);
# a layout from the other design (after `--design`) switches to this design's default (classic / btop)
case "$(readlink "$HYPR/waybar/config" 2>/dev/null)" in
  */configs/*Retro-*) layout_fits "$(basename "$(readlink "$HYPR/waybar/config")")" \
                        || ln -sf "$HYPR/waybar/configs/$(default_layout)" "$HYPR/waybar/config" ;;
  *) ln -sf "$HYPR/waybar/configs/$(default_layout)" "$HYPR/waybar/config" ;;
esac
ln -sf "$HYPR/waybar/style/$FILE.css" "$HYPR/waybar/style.css"

# ---- Rofi: config.rasi loads themes/current.rasi ----
ln -sf "$HYPR/rofi/themes/$FILE.rasi" "$HYPR/rofi/themes/current.rasi"

# ---- Rofi app launcher: Mission Control grid (launcher.sh, SUPER+D) ----
render rofi-launcher.rasi "$HYPR/rofi/retro-launcher.rasi"
render rofi-clipboard.rasi "$HYPR/rofi/retro-clipboard.rasi"
[ -d "$RETRO_DIR/widgets" ] && render widgets-theme.qml "$RETRO_DIR/widgets/Theme.qml"   # desktop widgets recolor live
[ -d "$RETRO_DIR/panels" ] && render widgets-theme.qml "$RETRO_DIR/panels/Theme.qml"     # control center and overview
apply_font
browser_colors

# ---- Starship prompt: only while ~/.config/starship.toml is ours (or missing) ----
STARSHIP_CFG="$HOME/.config/starship.toml"
if [ ! -f "$STARSHIP_CFG" ] || head -n1 "$STARSHIP_CFG" | grep -q '^# Retro Orbit prompt'; then
  render starship.toml "$STARSHIP_CFG"
fi

# ---- Kitty: kitty.conf includes themes/current.conf ----
ln -sf "$CFG_HOME/kitty/themes/$FILE.conf" "$CFG_HOME/kitty/themes/current.conf"

# ---- Wlogout: the theme's layout, style and icons into ~/.config/wlogout (bin/power-menu.sh) ----
if [ -d "$WLOGOUT_THEMES/$FILE" ]; then
  mkdir -p "$CFG_HOME/wlogout"
  cp -rf "$WLOGOUT_THEMES/$FILE/." "$CFG_HOME/wlogout/"
fi

# ---- Lock screen (hyprlock reads ~/.config/hypr/hyprlock.conf) ----
if [ -f "$HYPR/hyprlock.conf" ] && [ ! -f "$RETRO_DIR/hyprlock.conf.orig" ] && [ ! -f "$RETRO_DIR/hyprlock.conf.kooldots" ] \
   && ! grep -q 'Retro Orbit' "$HYPR/hyprlock.conf"; then
  cp -f "$HYPR/hyprlock.conf" "$RETRO_DIR/hyprlock.conf.orig"
fi
render hyprlock.conf "$HYPR/hyprlock.conf"

# ---- Notifications, GTK and Qt apps (skipped after --restore-apps until --apps) ----
[ -f "$RETRO_DIR/.apps-skip" ] || apply_apps

# ---- Spotify + Discord (whichever are set up) ----
MEDIA_NOTE=""
[ -f "$RETRO_DIR/.discord-skip" ] && discord_dirs() { :; }
apply_media

# ---- Fastfetch preset ----
render fastfetch.jsonc "${XDG_CONFIG_HOME:-$HOME/.config}/fastfetch/retro-orbit.jsonc"

# ---- btop: a retro-orbit color theme, picked in btop.conf; a running btop reloads on SIGUSR2 ----
BTOP_CFG="${XDG_CONFIG_HOME:-$HOME/.config}/btop"
render btop.theme "$BTOP_CFG/themes/retro-orbit.theme"
if [ -f "$BTOP_CFG/btop.conf" ]; then
  grep -q '^color_theme = "retro-orbit"' "$BTOP_CFG/btop.conf" || sed -i 's|^color_theme = .*|color_theme = "retro-orbit"|' "$BTOP_CFG/btop.conf"
else
  echo 'color_theme = "retro-orbit"' > "$BTOP_CFG/btop.conf"   # btop adds its other defaults on first run
fi
pkill -USR2 -x btop 2>/dev/null

# ---- Obsidian: the snippet in every vault turned on with --obsidian (Obsidian reloads it by itself) ----
obsidian_render

echo "$THEME" > "$STATE"
[ "${RETRO_NO_RELOAD:-0}" = "1" ] && { echo "Rendered $THEME (no reload)"; exit 0; }

# ---------------- apply live ----------------
WALL="$(wall_for "$THEME" "$FILE")"

set_wallpaper "$WALL"
apply_colors   # window borders and corners, cava, swaync
# Waybar and swaync reload in place (no restart, no flicker); widgets recolor live from Theme.qml
if pidof waybar >/dev/null 2>&1; then
  pkill -USR2 -x waybar 2>/dev/null || true   # SIGUSR2: Waybar re-reads its config and style.css
  command -v swaync-client >/dev/null 2>&1 && (timeout 3 swaync-client -R --skip-wait >/dev/null 2>&1 &)
else
  "$RETRO_DIR/bin/refresh.sh" >/dev/null 2>&1 &
fi

# Drifting-star wallpaper follows the theme (only if turned on, and only on the charger)
[ -x "$RETRO_DIR/live-wallpaper.sh" ] && setsid -f "$RETRO_DIR/live-wallpaper.sh" sync >/dev/null 2>&1

# Open Kitty windows pick up the new colors
for pid in $(pidof kitty 2>/dev/null); do kill -SIGUSR1 "$pid" 2>/dev/null || true; done

# Boot screens (GRUB + Plymouth): once --boot has set up the watcher service, writing the
# theme name here is all it takes — the root service validates it and rebuilds in the background.
BOOT_NOTE=""
# (a Custom theme has no root-owned copy, so the boot screens keep the last built-in theme)
if [ -f "$RETRO_DIR/.boot-enabled" ] && { [ -f "/usr/local/share/retro-orbit/themes/$THEME.palette" ] || [ ! -d /usr/local/share/retro-orbit/themes ]; }; then
  if [ -w /var/lib/retro-orbit/boot-request ] && [ -f /etc/systemd/system/retro-orbit-boot.path ]; then
    printf '%s %s\n' "$THEME" "$(tr -cd 'a-z-' < "$RETRO_DIR/design" 2>/dev/null || echo new-age)" > /var/lib/retro-orbit/boot-request
    BOOT_NOTE=" Boot screens are updating in the background (about a minute)."
  else
    BOOT_NOTE=" Run 'retro-theme --boot' once more to make the boot screens switch automatically."
  fi
fi

# Login screen (SDDM): follow the theme once you've opted in with --login.
# Updates silently if sudo still remembers your password; otherwise leaves a reminder.
LOGIN_NOTE=""
if [ -f "$RETRO_DIR/.login-enabled" ]; then
  apply_login noninteractive >/dev/null 2>&1 \
    || LOGIN_NOTE=" Login screen didn't change — run 'retro-theme --login' once to fix."
fi

command -v notify-send >/dev/null 2>&1 && notify-send -a "Retro Orbit" "Retro Orbit" "Switched to $LABEL.$LOGIN_NOTE${BOOT_NOTE:-}${MEDIA_NOTE:-}" || true
[ -n "$LOGIN_NOTE" ] && echo "${LOGIN_NOTE# }"
[ -n "${BOOT_NOTE:-}" ] && echo "${BOOT_NOTE# }"
exit 0

