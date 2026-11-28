#!/usr/bin/env bash
# Retro Orbit theme switcher
#   retro-theme.sh               → pick a theme from a Rofi menu
#   retro-theme.sh red-planet    → switch straight to a theme
#   retro-theme.sh --list        → list themes
#   retro-theme.sh --reapply     → re-apply the current theme (e.g. after wallust ran)

set -euo pipefail

RETRO_DIR="${RETRO_DIR:-$HOME/.config/retro-orbit}"
CFG="$HOME/.config"
WALLDIR="$HOME/Pictures/wallpapers"
STATE="$RETRO_DIR/current"

themes() { for f in "$RETRO_DIR"/themes/*.palette; do basename "$f" .palette; done; }

label_of() { ( source "$RETRO_DIR/themes/$1.palette"; echo "$LABEL" ); }

hex_rgb() {  # "#E8742C" → "232;116;44"
  local h="${1#\#}"
  printf '%d;%d;%d' "0x${h:0:2}" "0x${h:2:2}" "0x${h:4:2}"
}

pick() {
  if ! command -v rofi >/dev/null 2>&1; then
    echo "Usage: $(basename "$0") <theme>   (themes: $(themes | tr '\n' ' '))"; exit 1
  fi
  local current="" menu="" choice
  [ -f "$STATE" ] && current="$(cat "$STATE")"
  for t in $(themes); do
    mark="  "; [ "$t" = "$current" ] && mark="● "
    menu+="${mark}$(label_of "$t")|$t"$'\n'
  done
  choice="$(printf '%s' "$menu" | cut -d'|' -f1 | rofi -dmenu -i -p "theme" -no-custom)" || exit 0
  printf '%s' "$menu" | grep -F "${choice}|" | head -n1 | cut -d'|' -f2
}

render() {  # render <template> <output>
  local tpl="$RETRO_DIR/templates/$1" out="$2"
  mkdir -p "$(dirname "$out")"
  local script=""
  for k in NAME LABEL MISSION BG BG2 FG ACCENT ON_ACCENT ACCENT2 WARN COOL MUTED BAR_BORDER LAUNCHER_BG LAUNCHER_FG INPUT_BG; do
    script+="s|{{${k}}}|${!k}|g;"
  done
  for k in ACCENT ACCENT2 FG BG2; do
    local v="${!k}"
    script+="s|{{${k}_HEX}}|${v#\#}|g;s|{{${k}_RGB}}|$(hex_rgb "$v")|g;"
  done
  sed "$script" "$tpl" > "$out"
}

case "${1:-}" in
  --list)    for t in $(themes); do printf '%-12s %s\n' "$t" "$(label_of "$t")"; done; exit 0 ;;
  --reapply) THEME="$(cat "$STATE" 2>/dev/null || echo orbit)" ;;
  "")        THEME="$(pick)"; [ -z "$THEME" ] && exit 0 ;;
  *)         THEME="$1" ;;
esac

PALETTE="$RETRO_DIR/themes/$THEME.palette"
if [ ! -f "$PALETTE" ]; then
  echo "Unknown theme '$THEME'. Themes: $(themes | tr '\n' ' ')"; exit 1
fi

NAME="$THEME"
# shellcheck source=/dev/null
source "$PALETTE"

render waybar-layout.jsonc "$CFG/waybar/configs/[TOP] Retro Orbit"
render waybar-style.css    "$CFG/waybar/style/[Retro] Orbit.css"
render rofi.rasi           "$CFG/rofi/themes/RetroOrbit.rasi"
render kitty.conf          "$CFG/kitty/retro-orbit.conf"
render hypr.conf           "$CFG/hypr/UserConfigs/RetroOrbit.conf"
render fastfetch.jsonc     "$CFG/fastfetch/retro-orbit.jsonc"

mkdir -p "$WALLDIR"
WALL="$WALLDIR/retro-$THEME.png"
cp "$RETRO_DIR/wallpapers/$THEME.png" "$WALL"
echo "$THEME" > "$STATE"

[ "${RETRO_NO_RELOAD:-0}" = "1" ] && { echo "Rendered $THEME (no reload)"; exit 0; }

# ---- apply live ----
command -v swww >/dev/null 2>&1 && \
  swww img "$WALL" --transition-type grow --transition-pos 0.85,0.9 --transition-duration 1.2 || true
command -v hyprctl >/dev/null 2>&1 && hyprctl reload >/dev/null || true
if command -v waybar >/dev/null 2>&1; then
  pkill -x waybar 2>/dev/null || true
  sleep 0.4
  setsid -f waybar >/dev/null 2>&1 || true
fi
pkill -SIGUSR1 -x kitty 2>/dev/null || true
command -v notify-send >/dev/null 2>&1 && notify-send "Retro Orbit" "Switched to $LABEL" || true
