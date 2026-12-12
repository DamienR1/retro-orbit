#!/usr/bin/env bash
# Retro Orbit — screenshots to ~/Pictures/Screenshots and the clipboard.
#   screenshot.sh now | area | window | in5
RD="${RETRO_DIR:-${XDG_CONFIG_HOME:-$HOME/.config}/retro-orbit}"
DIR="$(xdg-user-dir PICTURES 2>/dev/null || echo "$HOME/Pictures")/Screenshots"
mkdir -p "$DIR"
OUT="$DIR/Screenshot_$(date +%Y-%m-%d_%H-%M-%S).png"

case "${1:-now}" in
  now)    grim "$OUT" ;;
  area)   geo="$(slurp -d)" || exit 0; grim -g "$geo" "$OUT" ;;
  window) geo="$(hyprctl -j activewindow | jq -r '"\(.at[0]),\(.at[1]) \(.size[0])x\(.size[1])"')" || exit 1
          grim -g "$geo" "$OUT" ;;
  in5)    for s in 5 4 3 2 1; do notify-send -e -h string:x-canonical-private-synchronous:retro-shot -u low "Screenshot in $s"; sleep 1; done
          grim "$OUT" ;;
  *) sed -n '3p' "$0"; exit 1 ;;
esac || { "$RD/bin/sound.sh" error & exit 1; }

wl-copy < "$OUT"
"$RD/bin/sound.sh" screenshot &
notify-send -a "Retro Orbit" -i "$OUT" "Screenshot saved" "$(basename "$OUT") · copied to clipboard"
