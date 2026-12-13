#!/usr/bin/env bash
# Retro Orbit — wallpapers (SUPER+SPACE → Appearance → Wallpaper…)
#   wallpaper.sh pick         → grid of thumbnails: the theme's own wallpaper plus every image in ~/Wallpapers
#   wallpaper.sh set <image>  → use that image with the current theme (each theme remembers its own pick)
#   wallpaper.sh reset        → back to the theme's own wallpaper
#   wallpaper.sh folder       → open ~/Wallpapers (drop images there: png, jpg, webp)
# The animated wallpaper pauses while a theme uses a picked image.
set -uo pipefail

RD="${RETRO_DIR:-${XDG_CONFIG_HOME:-$HOME/.config}/retro-orbit}"
RT="$RD/retro-theme.sh"
DIR="$HOME/Wallpapers"
CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/retro-orbit/wall-thumbs"
cfg="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/rofi/config.rasi"; [ -f "$cfg" ] || cfg=""
note() { notify-send -a "Retro Orbit" "Retro Orbit" "$1" 2>/dev/null; echo "$1"; }
theme() { cat "$RD/current" 2>/dev/null || echo orbit; }

thumb() {  # thumb <image> → a cached 320x180 thumbnail
  local key; key="$(printf '%s' "$1" | md5sum | cut -c1-16)"
  local t="$CACHE/$key.png"
  if [ ! -f "$t" ] || [ "$1" -nt "$t" ]; then
    mkdir -p "$CACHE"; magick "${1}[0]" -resize 320x180^ -gravity center -extent 320x180 "$t" 2>/dev/null
  fi
  echo "$t"
}

set_wall() {  # set_wall <image>: a png copy per theme, so theme switches bring each pick back
  local img="$1" t; t="$(theme)"
  [ -f "$img" ] || { note "No such image: $img"; exit 1; }
  magick "${img}[0]" -resize '3840x2160>' "$RD/wallpaper-$t.png.tmp.png" 2>/dev/null \
    && mv -f "$RD/wallpaper-$t.png.tmp.png" "$RD/wallpaper-$t.png" || { note "Couldn't read that image."; exit 1; }
  "$RT" --reapply >/dev/null 2>&1
  "$RD/live-wallpaper.sh" sync >/dev/null 2>&1 || true
  note "Wallpaper set for the $t theme."
}

rows() {  # 3 rows of thumbnails on screens at least 1000 px tall (logical), else 2
  local h; h="$(hyprctl -j monitors 2>/dev/null | jq -r '[.[] | select(.focused)][0] | (.height / .scale | floor)' 2>/dev/null)"
  [ "${h:-0}" -ge 1000 ] 2>/dev/null && echo 3 || echo 2
}
pick() {
  command -v magick >/dev/null 2>&1 || { note "The wallpaper picker needs ImageMagick."; exit 1; }
  mkdir -p "$DIR"
  local own imgs=() labels=() i choice t; t="$(theme)"
  own="$RD/wallpapers/$t.png"
  imgs+=("$own"); labels+=("Theme's own")
  while IFS= read -r f; do imgs+=("$f"); labels+=("$(basename "${f%.*}")"); done \
    < <(find "$DIR" -maxdepth 2 -type f \( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' \) | sort)
  choice="$( { for i in "${!imgs[@]}"; do printf '%s\0icon\x1f%s\n' "${labels[$i]}" "$(thumb "${imgs[$i]}")"; done
              printf '%s\0icon\x1f%s\n' "Open the folder (drop images here)" folder-pictures; } \
    | rofi -dmenu -i -format i -show-icons -p "Wallpaper" ${cfg:+-config "$cfg"} \
        -theme-str "window { width: 1180px; } listview { columns: 4; lines: $(rows); spacing: 12px; flow: horizontal; } element { orientation: vertical; padding: 8px; } element-icon { size: 170px; } element-text { horizontal-align: 0.5; }")" || exit 0
  [[ "$choice" =~ ^[0-9]+$ ]] || exit 0
  if [ "$choice" = "${#imgs[@]}" ]; then folder; exit 0; fi
  if [ "$choice" = 0 ]; then reset; exit 0; fi
  set_wall "${imgs[$choice]}"
  # colors from it too? (only when that option was installed: retro-theme --from-wallpaper)
  if [ -f "$RD/.wallcolors" ]; then
    local a; a="$(printf 'Keep the theme colors\nUse colors from this wallpaper\n' | rofi -dmenu -i -p "Colors" -l 2 ${cfg:+-config "$cfg"})" || exit 0
    [ "$a" = "Use colors from this wallpaper" ] && "$RT" --from-wallpaper "${imgs[$choice]}" >/dev/null && note "Custom theme made from that wallpaper."
  fi
}

reset() { rm -f "$RD/wallpaper-$(theme).png"; "$RT" --reapply >/dev/null 2>&1; "$RD/live-wallpaper.sh" sync >/dev/null 2>&1 || true; note "Back to the theme's own wallpaper."; }
folder() { mkdir -p "$DIR"; setsid -f xdg-open "$DIR" >/dev/null 2>&1 || setsid -f thunar "$DIR" >/dev/null 2>&1; }

case "${1:-}" in
  pick) pick ;;
  set) [ -n "${2:-}" ] || { echo "usage: wallpaper.sh set <image>"; exit 1; }; set_wall "$2" ;;
  reset) reset ;;
  folder) folder ;;
  *) sed -n '3,7p' "$0" | sed 's/^# *//'; exit 1 ;;
esac
