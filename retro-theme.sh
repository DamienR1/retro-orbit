#!/usr/bin/env bash
# Retro Orbit theme switcher for KoolDots (JaKooLit / LinuxBeginnings Hyprland-Dots, Lua config)
#
#   retro-theme                → pick a theme from a Rofi menu
#   retro-theme red-planet     → switch everything to one theme
#   retro-theme --list         → list themes
#   retro-theme --render       → (re)write every theme file into the KoolDots pickers, apply nothing
#   retro-theme --reapply      → re-apply the current theme (e.g. after a wallpaper change recolored things)
#   retro-theme --startup      → (runs at login) restore the palette + borders after KoolDots' wallpaper pass
#   retro-theme --restore-lock → put the original KoolDots lock screen back (until the next theme switch)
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
#   retro-theme --discord      → (re)apply the Discord theme for Vencord / Vesktop (done automatically on switches)
#   retro-theme --badge mk2|mk3 → which mission badge the wallpapers, lock/login/logout and boot screens show
#   retro-theme --design retro|new-age → retro (btop / ASCII-art look) or new age (stripes and sticker badges) designs
#   retro-theme --autohide on|off → hide the bar while the focused workspace has no windows
#   retro-theme --animations   → use the Retro Orbit docking window animations
#   retro-theme --restore-animations → put your previous window animations back
#   retro-theme --layout [classic|islands|patches|split|btop|panels] → bar layout (menu without a name; also SUPER+ALT+B);
#                                btop and panels belong to the retro design, the others to new age
#   retro-theme --kooldots-tools on|off → KoolDots' own theme tools (wallpaper picker, rainbow borders, …); off by default
#   retro-theme --sounds on|off|toggle → system sound effects (volume, screenshot, login chime); fuel alerts still sound
#   retro-theme --opacity solid|default → every window 100% opaque, or back to KoolDots' see-through look
#
# Every theme's pieces also show up on their own in the KoolDots menus:
#   Bar layout     SUPER+ALT+B   → the four Retro layouts (◐ menu → Bar layout)
#   Waybar style   SUPER+CTRL+B  → Retro-Orbit / Retro-Expedition / Retro-Red-Planet
#   Rofi theme     SUPER+CTRL+R  → Retro-*
#   Kitty theme    SUPER+CTRL+K  → Retro-*
#   Wallpaper      SUPER+W       → Retro-*.png
#   Wlogout theme  (wlogout theme picker) → Retro-*

set -uo pipefail

RETRO_DIR="${RETRO_DIR:-${XDG_CONFIG_HOME:-$HOME/.config}/retro-orbit}"
HYPR="${XDG_CONFIG_HOME:-$HOME/.config}/hypr"
WLOGOUT_THEMES="${XDG_CONFIG_HOME:-$HOME/.config}/wlogout/themes"
PICTURES_DIR="$(xdg-user-dir PICTURES 2>/dev/null || echo "$HOME/Pictures")"
WALLDIR="$PICTURES_DIR/wallpapers"
STATE="$RETRO_DIR/current"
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
    # Something (e.g. KoolDots' "SDDM wallpaper" option, which edits theme.conf with sudo sed -i)
    # replaced the link with a root-owned file. Re-link quietly if sudo still remembers the
    # password; otherwise the switch notification asks for `retro-theme --login`.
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
  if command -v wallust >/dev/null 2>&1; then
    wallust_args=()
    # shellcheck source=/dev/null
    [ -f "$HYPR/scripts/WallustConfig.sh" ] && . "$HYPR/scripts/WallustConfig.sh"
    wallust "${wallust_args[@]}" cs "$RETRO_DIR/wallust/$THEME.json" \
      > "$RETRO_DIR/wallust.log" 2>&1 || echo "wallust couldn't apply the palette (see $RETRO_DIR/wallust.log)"
  fi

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
  # Hyprland reads border colors from this file on every config reload (e.g. when the lid
  # opens). Make sure it holds the Retro palette even if wallust didn't apply it.
  local hfile="$HYPR/wallust/wallust-hyprland.conf"
  if ! grep -qi "^\$color12 = rgb(${ACCENT#\#})" "$hfile" 2>/dev/null; then
    mkdir -p "$(dirname "$hfile")"
    python3 - "$RETRO_DIR/wallust/$THEME.json" "$hfile" <<'PY' 2>/dev/null || true
import json, sys
d = json.load(open(sys.argv[1]))
sp, c = d["special"], d["colors"]
lines = ["# Retro Orbit palette (written by retro-theme)",
         f"$background = rgb({sp['background'].lstrip('#')})",
         f"$foreground = rgb({sp['foreground'].lstrip('#')})"]
lines += [f"$color{i} = rgb({c['color' + str(i)].lstrip('#')})" for i in range(16)]
open(sys.argv[2], "w").write("\n".join(lines) + "\n")
PY
  fi
  # Window borders straight from the palette, so they don't depend on wallust
  if command -v hyprctl >/dev/null 2>&1; then
    hyprctl eval "hl.config({ general = { col = { active_border = 'rgb(${ACCENT#\#})', inactive_border = 'rgb(${BG2#\#})' } }, decoration = { shadow = { color = 'rgb(${ACCENT#\#})', color_inactive = 'rgb(${BG2#\#})' } } })" >/dev/null 2>&1 || true
  fi
  command -v swaync-client >/dev/null 2>&1 && swaync-client --reload-css >/dev/null 2>&1 || true
}

CFG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"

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
  # notification icons (KoolDots' Volume.sh / Brightness.sh): theme-coloured, same file names; the originals are kept once
  if [ -d "$CFG_HOME/swaync/icons" ]; then
    [ -d "$RETRO_DIR/originals/swaync-icons" ] || cp -r "$CFG_HOME/swaync/icons" "$RETRO_DIR/originals/swaync-icons"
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
}

apply_extras() {  # cursor, folder icons, sounds (palette must be loaded)
  install_extras
  local cur="$FILE-Cursor" ico="$FILE-Icons" v q s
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
  # sounds (KoolDots' Sounds.sh plays ~/.config/hypr/sounds/*.ogg when present)
  mkdir -p "$HYPR/sounds"
  for s in volume screenshot error notification login; do
    save_original "$HYPR/sounds/$s.ogg" "sound-$s.ogg"
    cp -f "$RETRO_DIR/extras/sounds/$s.ogg" "$HYPR/sounds/$s.ogg" 2>/dev/null || true
  done
  # notification beep: a swaync script hook
  local sw="$CFG_HOME/swaync/config.json"
  if [ -f "$sw" ] && command -v python3 >/dev/null && ! grep -q 'retro-orbit-beep' "$sw"; then
    save_original "$sw" swaync-config.json
    python3 - "$sw" "$RETRO_DIR/extras/notify-sound.sh" <<'PY' && { command -v swaync-client >/dev/null && swaync-client -R >/dev/null 2>&1; true; }
import json, sys
path, hook = sys.argv[1], sys.argv[2]
d = json.load(open(path))
d.setdefault("scripts", {})["retro-orbit-beep"] = {"exec": hook, "app-name": ".*"}
d["script-fail-notify"] = False
json.dump(d, open(path, "w"), indent=2)
PY
  fi
}

# App themes and the KoolDots tools/layout helpers live in lib/ next to this script
RETRO_LIB="$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/lib"
[ -d "$RETRO_LIB" ] || RETRO_LIB="$RETRO_DIR/lib"
# shellcheck source=lib/apps.sh
source "$RETRO_LIB/apps.sh"
# shellcheck source=lib/kooldots.sh
source "$RETRO_LIB/kooldots.sh"

clock_time() {  # follow KoolDots' 12H/24H clock setting (ToggleWaybarTime.sh edits its Modules file)
  if grep -qE '^[[:space:]]*"format":.*%I' "$HYPR/waybar/Modules" 2>/dev/null; then
    echo "%I:%M %p"
  else
    echo "%H:%M"
  fi
}

render() {  # render <template> <output>   (uses the palette variables currently loaded)
  local tpl="$RETRO_DIR/templates/$1" out="$2" script=""
  mkdir -p "$(dirname "$out")"
  for k in NAME LABEL FILE MISSION BG BG2 FG ACCENT ON_ACCENT ACCENT2 WARN COOL MUTED BAR_BORDER LAUNCHER_BG LAUNCHER_FG INPUT_BG BAR_BG BAR_FG BAR_OUTLINE BAR_ACTIVE BAR_ACTIVE_FG BAR_DOT BAR_PILL BAR_PILL_FG STRIPE1 STRIPE2 STRIPE3 STRIPE4 MENU_SEL MENU_SEL_FG APP_SEL APP_SEL_FG CLOCK_TIME; do
    script+="s|{{${k}}}|${!k:-}|g;"
  done
  for k in BG BG2 FG ACCENT ON_ACCENT ACCENT2 WARN COOL MUTED BAR_BG BAR_FG BAR_OUTLINE BAR_ACTIVE BAR_ACTIVE_FG BAR_DOT BAR_PILL BAR_PILL_FG STRIPE1 STRIPE2 STRIPE3 STRIPE4 MENU_SEL MENU_SEL_FG APP_SEL APP_SEL_FG; do
    local v="${!k:-#000000}"
    script+="s|{{${k}_HEX}}|${v#\#}|g;s|{{${k}_RGB}}|$(hex_rgb "$v")|g;s|{{${k}_RGBC}}|$(hex_rgb "$v" | tr ';' ',')|g;"
  done
  sed "$script" "$tpl" > "$out"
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

render_theme_files() {  # every theme → its own entry in each KoolDots picker
  local t
  for t in $(themes); do
    (
      NAME="$t"; source "$RETRO_DIR/themes/$t.palette"
      render waybar-style.css "$HYPR/waybar/style/$FILE.css"
      render rofi.rasi        "$HYPR/rofi/themes/$FILE.rasi"
      render kitty.conf       "$HYPR/UserConfigs/kitty-themes/$FILE.conf"
      render wallust.json     "$RETRO_DIR/wallust/$t.json"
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
    rm -f "$HYPR/waybar/configs/DUAL-Retro-Split" )   # old name
  [ -x "$RETRO_DIR/bar-autohide.sh" ] && "$RETRO_DIR/bar-autohide.sh" apply
}

sounds_apply() {  # sounds_apply on|off — KoolDots' volume/screenshot/error sounds + app event sounds
  local want="$1" snd="$HYPR/scripts/Sounds.sh" v=false
  [ "$want" = off ] && v=true
  [ -f "$snd" ] && sed -i -E "s/^mute=(true|false)/mute=$v/" "$snd"
  if command -v gsettings >/dev/null 2>&1; then
    if [ "$want" = off ]; then gsettings set org.gnome.desktop.sound event-sounds false 2>/dev/null
    else gsettings set org.gnome.desktop.sound event-sounds true 2>/dev/null; fi
  fi
  return 0
}

pick() {
  command -v rofi >/dev/null 2>&1 || { echo "Usage: retro-theme <$(themes | tr '\n' '|')>"; exit 1; }
  local current="" menu="" choice rofi_cfg=()
  [ -f "$STATE" ] && current="$(cat "$STATE")"
  [ -f "$HYPR/rofi/config.rasi" ] && rofi_cfg=(-config "$HYPR/rofi/config.rasi")
  if [ "$(cat "$RETRO_DIR/design" 2>/dev/null)" = "retro" ]; then menu+="▣ Design: retro (switch to new age)|__design"$'\n'
  else menu+="◇ Design: new age (switch to retro)|__design"$'\n'; fi
  for t in $(themes); do
    local mark=""; [ "$t" = "$current" ] && mark="👉 "
    menu+="${mark}$(label_of "$t")|$t"$'\n'
  done
  # Animate: drifting stars on new age, the turning ASCII planet on retro (live-wallpaper.sh picks)
  if [ -f "$RETRO_DIR/.live-enabled" ]; then menu+="✦ Animate: on (turn off)|__live"$'\n'
  else menu+="✧ Animate: off (turn on)|__live"$'\n'; fi
  menu+="▤ Bar layout…|__layout"$'\n'
  if [ -f "$RETRO_DIR/.bar-autohide" ]; then menu+="▁ Hide bar on empty workspaces: ✓ ON|__autohide"$'\n'
  else menu+="▔ Hide bar on empty workspaces: ✗ OFF|__autohide"$'\n'; fi
  [ -d "$RETRO_DIR/widgets" ] && menu+="▦ Desktop widgets…|__widgets"$'\n'
  if [ -d "$RETRO_DIR/widgets" ]; then
    if [ -f "$RETRO_DIR/.blackout-on" ]; then menu+="◼ Black background behind windows: on (turn off)|__blackout"$'\n'
    else menu+="◻ Black background behind windows: off (turn on)|__blackout"$'\n'; fi
  fi
  if [ -f "$RETRO_DIR/.sounds-off" ]; then menu+="🔇 Sound effects: off (turn on)|__sounds"$'\n'
  else menu+="🔊 Sound effects: on (turn off)|__sounds"$'\n'; fi
  choice="$(printf '%s' "$menu" | cut -d'|' -f1 | rofi -dmenu -i -p "Retro Orbit" "${rofi_cfg[@]}")" || exit 0
  [ -z "$choice" ] && exit 0
  printf '%s' "$menu" | grep -F "${choice}|" | head -n1 | cut -d'|' -f2
}

case "${1:-}" in
  --help|-h) sed -n '3,/^set -uo/p' "$0" | sed '$d' | sed 's/^# \{0,1\}//'; exit 0 ;;
  --list)    for t in $(themes); do printf '%-12s %s\n' "$t" "$(label_of "$t")"; done; exit 0 ;;
  --render)  render_theme_files; echo "Theme files written"; exit 0 ;;
  --reapply) THEME="$(cat "$STATE" 2>/dev/null || echo orbit)" ;;
  --startup)
    # Run at login: KoolDots' wallpaper pass rewrites colors from the wallpaper,
    # so wait for it to finish, then put the Retro palette and borders back.
    [ -f "$STATE" ] || exit 0
    sleep 3
    for _ in $(seq 1 60); do
      pgrep -f 'WallustSwww\.sh|WallpaperDaemon\.sh' >/dev/null 2>&1 || break
      sleep 0.5
    done
    THEME="$(cat "$STATE")"; NAME="$THEME"
    [ -f "$RETRO_DIR/themes/$THEME.palette" ] || exit 0
    source "$RETRO_DIR/themes/$THEME.palette"
    apply_colors
    if [ -f "$RETRO_DIR/.widgets-on" ] || [ -f "$RETRO_DIR/.blackout-on" ]; then
      render widgets-theme.qml "$RETRO_DIR/widgets/Theme.qml"
      widgets_start
    fi
    if [ ! -f "$RETRO_DIR/.apps-skip" ]; then
      command -v hyprctl >/dev/null && hyprctl setcursor "$FILE-Cursor" 24 >/dev/null 2>&1
      mark="${XDG_RUNTIME_DIR:-/tmp}/retro-orbit-login-chime"
      [ -f "$RETRO_DIR/.sounds-off" ] && sounds_apply off   # KoolDots updates can reset Sounds.sh
      if [ ! -e "$mark" ] && [ ! -f "$RETRO_DIR/.sounds-off" ] && [ -f "$HYPR/sounds/login.ogg" ]; then
        touch "$mark"
        { command -v pw-play >/dev/null && pw-play "$HYPR/sounds/login.ogg"; } || { command -v paplay >/dev/null && paplay "$HYPR/sounds/login.ogg"; } || true
      fi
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
      cat "$RETRO_DIR/badge" 2>/dev/null > "$RETRO_DIR/.boot-badge" || echo mk3 > "$RETRO_DIR/.boot-badge"
      echo "Boot screens done (badge: $(tr 'a-z' 'A-Z' < "$RETRO_DIR/.boot-badge")). You'll see them at the next reboot."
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
    # Qt apps read the qt5ct/qt6ct colors only when this is set (KoolDots ships it commented out)
    UENV="$HYPR/UserConfigs/user_env.lua"
    if [ -f "$UENV" ] && grep -Eq '^[[:space:]]*--[[:space:]]*hl\.env\("QT_QPA_PLATFORMTHEME", "qt6ct"\)' "$UENV"; then
      save_original "$UENV" user_env.lua
      sed -i -E 's|^([[:space:]]*)--[[:space:]]*(hl\.env\("QT_QPA_PLATFORMTHEME", "qt6ct"\))|\1\2 -- enabled by Retro Orbit|' "$UENV"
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
    [ -f "$O/user_env.lua" ] && cp -f "$O/user_env.lua" "$HYPR/UserConfigs/user_env.lua"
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
    command -v swaync-client >/dev/null && { swaync-client -R; swaync-client --reload-css; } >/dev/null 2>&1
    echo "Original notification, GTK, Qt, cursor, icon and sound settings restored"
    exit 0 ;;
  --restore-login)
    dir="$(sddm_dir)" || { echo "SDDM theme simple_sddm_2 not found"; exit 1; }
    if [ -f "$dir/theme.conf.kooldots" ]; then
      sudo bash -c '
        d="$1"
        rm -f "$d/theme.conf"; cp -f "$d/theme.conf.kooldots" "$d/theme.conf"
        if [ -f "$d/Backgrounds/default.kooldots" ]; then rm -f "$d/Backgrounds/default"; cp -f "$d/Backgrounds/default.kooldots" "$d/Backgrounds/default"; fi
        for ext in jpg png; do
          if [ -f "$d/Backgrounds/default.$ext.kooldots" ]; then rm -f "$d/Backgrounds/default.$ext"; cp -f "$d/Backgrounds/default.$ext.kooldots" "$d/Backgrounds/default.$ext"; fi
        done
        rm -rf /var/lib/retro-orbit/sddm
        exit 0' _ "$dir" \
        && rm -f "$RETRO_DIR/.login-enabled" && echo "Original login screen restored"
    else
      echo "No saved original login screen found"
    fi
    exit 0 ;;
  --restore-lock)
    if [ -f "$RETRO_DIR/hyprlock.conf.kooldots" ]; then
      cp -f "$RETRO_DIR/hyprlock.conf.kooldots" "$HYPR/hyprlock.conf"; echo "Original lock screen restored"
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
  --steam)
    rm -f "$RETRO_DIR/.steam-skip"
    THEME="$(cat "$STATE" 2>/dev/null || echo orbit)"; NAME="$THEME"; source "$RETRO_DIR/themes/$THEME.palette"
    [ -n "$(steam_dirs)" ] || { echo "Couldn't find Steam. Install it (sudo pacman -S steam), open it once, then run this again."; exit 1; }
    write_steam_theme
    if ! millennium_installed; then
      echo "Steam theme written. It needs Millennium to show up — install it with:"
      echo "  curl -fsSL https://raw.githubusercontent.com/SteamClientHomebrew/Millennium/main/scripts/install.sh | bash"
      echo "then run  retro-theme --steam  again."; exit 0
    fi
    touch "$RETRO_DIR/.steam-enabled"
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
  --badge)
    want="$(printf '%s' "${2:-}" | tr 'A-Z' 'a-z' | tr -cd 'a-z0-9')"
    SRC="${RETRO_SRC:-$HOME/.local/share/retro-orbit}"
    if [ -z "$want" ]; then echo "Current badge: $(cat "$RETRO_DIR/badge" 2>/dev/null || echo mk3)"; exit 0; fi
    if [ "$want" != "mk3" ] && [ ! -d "$SRC/variants/$want" ]; then
      echo "No '$want' badge set. Available: mk3 $(for d in "$SRC"/variants/*/; do [ -d "$d" ] && basename "$d"; done | tr '\n' ' ')"; exit 1
    fi
    [ -f "$SRC/install.sh" ] || { echo "Retro Orbit's files aren't in $SRC — run the setup command once first."; exit 1; }
    echo "$want" > "$RETRO_DIR/badge"
    echo "Switching the mission badge to ${want^^}…"
    RETRO_FROM_SETUP=1 bash "$SRC/install.sh" "$(cat "$STATE" 2>/dev/null || echo orbit)" >/dev/null || exit 1
    echo "Done — wallpapers, lock, login and logout screens now show ${want^^}."
    if [ -f "$RETRO_DIR/.boot-enabled" ]; then
      echo "Now the boot menu and boot splash:"
      exec bash "$RETRO_DIR/retro-theme.sh" --boot
    fi
    exit 0 ;;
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
    RETRO_FROM_SETUP=1 bash "$SRC/install.sh" "$(cat "$STATE" 2>/dev/null || echo orbit)" >/dev/null || exit 1
    command -v notify-send >/dev/null 2>&1 && notify-send "Retro Orbit" "Design: ${want/-/ }" 2>/dev/null
    echo "Done — wallpapers, menus, lock, login and logout screens now use the ${want/-/ } design."
    if [ -f "$RETRO_DIR/.boot-enabled" ]; then
      echo "Now the boot menu and boot splash:"
      exec bash "$RETRO_DIR/retro-theme.sh" --boot
    fi
    exit 0 ;;
  --autohide)
    case "${2:-toggle}" in on|off|toggle|status) exec "$RETRO_DIR/bar-autohide.sh" "${2:-toggle}" ;;
      *) echo "usage: retro-theme --autohide on|off|toggle|status"; exit 1 ;; esac ;;
  --clock-sync)   # run by KoolDots' 12H/24H toggle (hooked in by the installer)
    THEME="$(cat "$STATE" 2>/dev/null || echo orbit)"; NAME="$THEME"; source "$RETRO_DIR/themes/$THEME.palette"
    CLOCK_TIME="$(clock_time)"
    render waybar-modules.jsonc "$HYPR/waybar/ModulesRetro"
    exit 0 ;;
  --layout)
    if [ -n "${2:-}" ]; then
      case "$2" in
        classic|orbit) set_layout TOP-Retro-Orbit ;; islands) set_layout TOP-Retro-Islands ;;
        patches) set_layout TOP-Retro-Patches ;; split) set_layout TOP-Retro-Split ;;
        btop) set_layout TOP-Retro-Btop ;; panels) set_layout TOP-Retro-Panels ;;
        *) echo "usage: retro-theme --layout [classic|islands|patches|split] (new age) or [btop|panels] (retro)"; exit 1 ;;
      esac
    else
      pick_layout
    fi
    exit 0 ;;
  --kooldots-tools)
    case "${2:-}" in
      off) kooldots_tools_off; MSG="KoolDots' theme tools are off (wallpaper picker, rainbow borders, waybar/rofi/kitty/wlogout/animation menus)." ;;
      on)  kooldots_tools_on;  MSG="KoolDots' theme tools are back." ;;
      *) echo "usage: retro-theme --kooldots-tools on|off"; exit 1 ;;
    esac
    command -v hyprctl >/dev/null 2>&1 && hyprctl reload >/dev/null 2>&1 || true
    echo "$MSG"; exit 0 ;;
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
  --opacity)
    UWR="$HYPR/UserConfigs/user_window_rules.lua"; UDEC="$HYPR/UserConfigs/user_decorations.lua"
    KCONF="$HYPR/UserConfigs/kitty.conf"; SAVED="$RETRO_DIR/opacity.before"
    START='-- >>> Retro Orbit: solid windows'; END='-- <<< Retro Orbit: solid windows'
    case "${2:-solid}" in
      solid|100|on)
        if [ ! -f "$SAVED" ]; then  # remember the old values once, for --opacity default
          { printf 'INACTIVE=%s\n' "$(grep -oE '^[[:space:]]*inactive_opacity[[:space:]]*=[[:space:]]*[0-9.]+' "$UDEC" 2>/dev/null | grep -oE '[0-9.]+$' | head -n1)"
            printf 'KITTY=%s\n' "$(grep -oE '^[[:space:]]*background_opacity[[:space:]]+[0-9.]+' "$KCONF" 2>/dev/null | awk '{print $2}' | head -n1)"
          } > "$SAVED"
        fi
        mkdir -p "$HYPR/UserConfigs"; touch "$UWR"
        sed -i "/^$START/,/^$END/d" "$UWR"
        # loaded after KoolDots' own rules, so it wins over their per-app transparency
        cat >> "$UWR" <<EOF
$START (undo: retro-theme --opacity default)
if hl.window_rule then
  hl.window_rule({ name = "retro-orbit-solid-windows", match = { class = ".*" }, opacity = "1.0 1.0" })
end
$END
EOF
        [ -f "$UDEC" ] && sed -i -E 's/^([[:space:]]*inactive_opacity[[:space:]]*=[[:space:]]*)[0-9.]+/\11.0/' "$UDEC"
        [ -f "$KCONF" ] && sed -i -E 's/^([[:space:]]*background_opacity[[:space:]]+)[0-9.]+/\11.0/' "$KCONF"
        MSG="Windows are now 100% opaque (focused and unfocused)." ;;
      default|off|restore)
        [ -f "$UWR" ] && sed -i "/^$START/,/^$END/d" "$UWR"
        INACTIVE=""; KITTY=""; [ -f "$SAVED" ] && . "$SAVED"
        [ -f "$UDEC" ] && sed -i -E "s/^([[:space:]]*inactive_opacity[[:space:]]*=[[:space:]]*)[0-9.]+/\1${INACTIVE:-0.95}/" "$UDEC"
        [ -f "$KCONF" ] && sed -i -E "s/^([[:space:]]*background_opacity[[:space:]]+)[0-9.]+/\1${KITTY:-0.9}/" "$KCONF"
        rm -f "$SAVED"
        MSG="Window transparency is back to the KoolDots defaults." ;;
      *) echo "usage: retro-theme --opacity solid|default"; exit 1 ;;
    esac
    command -v hyprctl >/dev/null 2>&1 && hyprctl reload >/dev/null 2>&1 || true
    for pid in $(pidof kitty 2>/dev/null); do kill -SIGUSR1 "$pid" 2>/dev/null || true; done
    echo "$MSG"; exit 0 ;;
  --animations)
    ANIM_DIR="$HYPR/animations"; UANIM="$HYPR/UserConfigs/user_animations.lua"
    PRESET="$ANIM_DIR/Retro Orbit - Docking.lua"
    [ -f "$PRESET" ] || { echo "Animation preset missing — run the setup command again."; exit 1; }
    if [ -f "$UANIM" ] && ! cmp -s "$PRESET" "$UANIM" && [ ! -f "$RETRO_DIR/user_animations.lua.before" ]; then
      cp -f "$UANIM" "$RETRO_DIR/user_animations.lua.before"
    fi
    mkdir -p "$HYPR/UserConfigs"
    cp -f "$PRESET" "$UANIM"
    echo "Retro Orbit - Docking" > "$HYPR/UserConfigs/.current_animation"
    command -v hyprctl >/dev/null 2>&1 && hyprctl reload >/dev/null 2>&1 || true
    echo "Window animations: Retro Orbit - Docking (also listed in the KoolDots Animations menu)"
    exit 0 ;;
  --restore-animations)
    UANIM="$HYPR/UserConfigs/user_animations.lua"
    if [ -f "$RETRO_DIR/user_animations.lua.before" ]; then
      cp -f "$RETRO_DIR/user_animations.lua.before" "$UANIM"; rm -f "$RETRO_DIR/user_animations.lua.before"
      rm -f "$HYPR/UserConfigs/.current_animation"
      command -v hyprctl >/dev/null 2>&1 && hyprctl reload >/dev/null 2>&1 || true
      echo "Previous window animations restored."
    else
      echo "No saved animations to restore — pick any preset from the KoolDots Animations menu."
    fi
    exit 0 ;;
  "")        THEME="$(pick)"; [ -z "$THEME" ] && exit 0
             if [ "$THEME" = "__live" ]; then exec "$RETRO_DIR/live-wallpaper.sh" toggle; fi
             if [ "$THEME" = "__design" ]; then exec bash "$RETRO_DIR/retro-theme.sh" --design toggle; fi
             if [ "$THEME" = "__sounds" ]; then exec bash "$RETRO_DIR/retro-theme.sh" --sounds toggle; fi
             if [ "$THEME" = "__layout" ]; then exec bash "$RETRO_DIR/retro-theme.sh" --layout; fi
             if [ "$THEME" = "__autohide" ]; then exec setsid -f "$RETRO_DIR/bar-autohide.sh" toggle; fi   # own session: it restarts the bar that launched it
             if [ "$THEME" = "__widgets" ]; then exec bash "$RETRO_DIR/retro-theme.sh" --widgets; fi
             if [ "$THEME" = "__blackout" ]; then exec bash "$RETRO_DIR/retro-theme.sh" --blackout toggle; fi ;;
  *)         THEME="$1" ;;
esac

PALETTE="$RETRO_DIR/themes/$THEME.palette"
[ -f "$PALETTE" ] || { echo "Unknown theme '$THEME'. Themes: $(themes | tr '\n' ' ')"; exit 1; }

render_theme_files
NAME="$THEME"; source "$PALETTE"

# ---- Waybar: same symlinks WaybarLayout.sh / WaybarStyles.sh manage ----
# Modules shared by every Retro layout, in this theme's colors (calendar highlights)
CLOCK_TIME="$(clock_time)"
render waybar-modules.jsonc "$HYPR/waybar/ModulesRetro"
# Keep whichever Retro layout you picked (SUPER+ALT+B / ◐ → Bar layout); anything else switches to the classic one
# A layout from the other design (after `--design`) switches to this design's default (classic / btop)
case "$(readlink "$HYPR/waybar/config" 2>/dev/null)" in
  */configs/DUAL-Retro-Split) ln -sf "$HYPR/waybar/configs/TOP-Retro-Split" "$HYPR/waybar/config" ;;
  */configs/*Retro-*) layout_fits "$(basename "$(readlink "$HYPR/waybar/config")")" \
                        || ln -sf "$HYPR/waybar/configs/$(default_layout)" "$HYPR/waybar/config" ;;
  *) ln -sf "$HYPR/waybar/configs/$(default_layout)" "$HYPR/waybar/config" ;;
esac
ln -sf "$HYPR/waybar/style/$FILE.css"         "$HYPR/waybar/style.css"

# ---- Rofi: same edit RofiThemeSelector.sh makes ----
ROFI_CFG="$HYPR/rofi/config.rasi"
if [ -f "$ROFI_CFG" ]; then
  sed -i -E 's/^(\s*@theme)/\/\/\1/' "$ROFI_CFG"
  echo "@theme \"~/.config/hypr/rofi/themes/$FILE.rasi\"" >> "$ROFI_CFG"
fi

# ---- Rofi app launcher: Mission Control grid (launcher.sh, SUPER+D) ----
render rofi-launcher.rasi "$HYPR/rofi/retro-launcher.rasi"
render rofi-clipboard.rasi "$HYPR/rofi/retro-clipboard.rasi"
[ -d "$RETRO_DIR/widgets" ] && render widgets-theme.qml "$RETRO_DIR/widgets/Theme.qml"   # desktop widgets recolor live

# ---- Starship prompt: only while ~/.config/starship.toml is ours (or missing) ----
STARSHIP_CFG="$HOME/.config/starship.toml"
if [ ! -f "$STARSHIP_CFG" ] || head -n1 "$STARSHIP_CFG" | grep -q '^# Retro Orbit prompt'; then
  render starship.toml "$STARSHIP_CFG"
fi

# The wallpaper effects menu (SUPER+SHIFT+W) paints a wallpaper preview behind its search bar,
# which clashes with the Retro pill search bar — switch that preview off.
FX_CFG="$HYPR/rofi/config-wallpaper-effect.rasi"
if [ -f "$FX_CFG" ] && grep -q '^[[:space:]]*background-image: url("~/.config/hypr/wallpaper_effects/.wallpaper_modified"' "$FX_CFG"; then
  [ -f "$RETRO_DIR/config-wallpaper-effect.rasi.kooldots" ] || cp -f "$FX_CFG" "$RETRO_DIR/config-wallpaper-effect.rasi.kooldots"
  sed -i 's|^\([[:space:]]*\)\(background-image: url("~/.config/hypr/wallpaper_effects/.wallpaper_modified", width);\)|\1/* retro-orbit: preview off — \2 */|' "$FX_CFG"
fi

# ---- Kitty: same edit Kitty_themes.sh makes ----
KITTY_CFG="$HYPR/UserConfigs/kitty.conf"
if [ -f "$KITTY_CFG" ]; then
  sed -i -E '/^[[:space:]]*include[[:space:]]+.*kitty-themes\/.*\.conf[[:space:]]*$/d' "$KITTY_CFG"
  echo "include ~/.config/hypr/UserConfigs/kitty-themes/$FILE.conf" >> "$KITTY_CFG"
fi

# ---- Wlogout: same apply step the KoolDots wlogout theme picker uses ----
if [ -x "$HYPR/scripts/RofiWlogoutTheme.sh" ] && [ -d "$WLOGOUT_THEMES/$FILE" ]; then
  "$HYPR/scripts/RofiWlogoutTheme.sh" --set "$FILE" --silent >/dev/null 2>&1 || true
fi

# ---- Lock screen (hyprlock reads ~/.config/hypr/hyprlock.conf) ----
if [ -f "$HYPR/hyprlock.conf" ] && [ ! -f "$RETRO_DIR/hyprlock.conf.kooldots" ] && ! grep -q 'Retro Orbit' "$HYPR/hyprlock.conf"; then
  cp -f "$HYPR/hyprlock.conf" "$RETRO_DIR/hyprlock.conf.kooldots"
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

echo "$THEME" > "$STATE"
[ "${RETRO_NO_RELOAD:-0}" = "1" ] && { echo "Rendered $THEME (no reload)"; exit 0; }

# ---------------- apply live ----------------
WALL="$WALLDIR/$FILE.png"

# Wallpaper (awww preferred, swww fallback — same as KoolDots' WallpaperCmd.sh)
if command -v awww >/dev/null 2>&1; then WWW=awww; elif command -v swww >/dev/null 2>&1; then WWW=swww; else WWW=""; fi
if [ -n "$WWW" ]; then
  "$WWW" img "$WALL" --transition-type grow --transition-pos 0.85,0.9 --transition-duration 1.2 >/dev/null 2>&1 || true
fi
mkdir -p "$HYPR/wallpaper_effects"
cp -f "$WALL" "$HYPR/wallpaper_effects/.wallpaper_current" 2>/dev/null || true
cp -f "$WALL" "$HYPR/wallpaper_effects/.wallpaper_base" 2>/dev/null || true
# KoolDots restores the wallpaper at login from these links (per-screen ones first),
# so point all of them at the theme's wallpaper too.
mkdir -p "$HYPR/rofi"
ln -sfn "$WALL" "$HYPR/rofi/.current_wallpaper"
for f in "$HYPR"/rofi/.current_wallpaper_* "$HYPR"/wallpaper_effects/.wallpaper_current_* "$HYPR"/wallpaper_effects/.wallpaper_base_*; do
  [ -e "$f" ] || [ -L "$f" ] || continue
  case "$f" in
    */rofi/.current_wallpaper_*) ln -sfn "$WALL" "$f" ;;
    *) rm -f "$f"; cp -f "$WALL" "$f" ;;
  esac
done
if command -v hyprctl >/dev/null 2>&1; then
  for mon in $(hyprctl monitors 2>/dev/null | awk '/^Monitor /{print $2}'); do
    ln -sfn "$WALL" "$HYPR/rofi/.current_wallpaper_$mon"
    cp -f "$WALL" "$HYPR/wallpaper_effects/.wallpaper_current_$mon" 2>/dev/null || true
  done
fi

# Palette → wallust (swaync, cava, …) and window borders
apply_colors

# Waybar, swaync, rofi — KoolDots' own refresh (restarts Waybar safely)
if [ -x "$HYPR/scripts/Refresh.sh" ]; then
  "$HYPR/scripts/Refresh.sh" >/dev/null 2>&1 &
elif command -v waybar >/dev/null 2>&1; then
  pkill -x waybar; sleep 0.4
  setsid -f waybar -c "$HYPR/waybar/config" -s "$HYPR/waybar/style.css" >/dev/null 2>&1
fi

# Drifting-star wallpaper follows the theme (only if turned on, and only on the charger)
[ -x "$RETRO_DIR/live-wallpaper.sh" ] && setsid -f "$RETRO_DIR/live-wallpaper.sh" sync >/dev/null 2>&1

# Open Kitty windows pick up the new colors
for pid in $(pidof kitty 2>/dev/null); do kill -SIGUSR1 "$pid" 2>/dev/null || true; done

# Boot screens (GRUB + Plymouth): once --boot has set up the watcher service, writing the
# theme name here is all it takes — the root service validates it and rebuilds in the background.
BOOT_NOTE=""
if [ -f "$RETRO_DIR/.boot-enabled" ]; then
  if [ -w /var/lib/retro-orbit/boot-request ] && [ -f /etc/systemd/system/retro-orbit-boot.path ]; then
    printf '%s\n' "$THEME" > /var/lib/retro-orbit/boot-request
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
    || LOGIN_NOTE=" Login screen didn't change (KoolDots' SDDM wallpaper option unlinks it) — run 'retro-theme --login' once to fix."
fi

command -v notify-send >/dev/null 2>&1 && notify-send -a "Retro Orbit" "Retro Orbit" "Switched to $LABEL.$LOGIN_NOTE${BOOT_NOTE:-}${MEDIA_NOTE:-}" || true
[ -n "$LOGIN_NOTE" ] && echo "${LOGIN_NOTE# }"
[ -n "${BOOT_NOTE:-}" ] && echo "${BOOT_NOTE# }"
exit 0

