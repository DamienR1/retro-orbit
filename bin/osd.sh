#!/usr/bin/env bash
# Retro Orbit — volume / brightness keys with a themed notification and sound.
#   osd.sh volume up|down|mute     osd.sh mic mute     osd.sh brightness up|down
RD="${RETRO_DIR:-${XDG_CONFIG_HOME:-$HOME/.config}/retro-orbit}"
ICONS="${XDG_CONFIG_HOME:-$HOME/.config}/swaync/icons"
STEP=5

notify() {  # notify <icon name> <text> <percent>
  command -v notify-send >/dev/null || return 0
  notify-send -e -a "Retro Orbit OSD" -h string:x-canonical-private-synchronous:retro-osd \
    -h int:value:"$3" -u low -i "$ICONS/$1.png" "$2"
}

vol_level() { wpctl get-volume @DEFAULT_AUDIO_SINK@ | awk '{print int($2*100)}'; }
vol_muted() { wpctl get-volume @DEFAULT_AUDIO_SINK@ | grep -q MUTED; }

case "$1 ${2:-}" in
  "volume up")   wpctl set-mute @DEFAULT_AUDIO_SINK@ 0; wpctl set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ "$STEP%+" ;;
  "volume down") wpctl set-volume @DEFAULT_AUDIO_SINK@ "$STEP%-" ;;
  "volume mute") wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle ;;
  "mic mute")
    wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle
    if wpctl get-volume @DEFAULT_AUDIO_SOURCE@ | grep -q MUTED; then notify microphone-mute "Microphone off" 0
    else notify microphone "Microphone on" 100; fi
    exit 0 ;;
  "brightness up")   brightnessctl -q -e4 -n2 set "$STEP%+" ;;
  "brightness down") brightnessctl -q -e4 -n2 set "$STEP%-" ;;
  *) sed -n '3p' "$0"; exit 1 ;;
esac

if [ "$1" = volume ]; then
  v="$(vol_level)"
  if vol_muted || [ "$v" -eq 0 ]; then notify volume-mute "Muted" 0
  elif [ "$v" -lt 34 ]; then notify volume-low "Volume $v%" "$v"
  elif [ "$v" -lt 67 ]; then notify volume-mid "Volume $v%" "$v"
  else notify volume-high "Volume $v%" "$v"; fi
  "$RD/bin/sound.sh" volume &
else
  b="$(brightnessctl -m | cut -d, -f4 | tr -d %)"
  i=$(( (b + 19) / 20 * 20 )); [ "$i" -lt 20 ] && i=20; [ "$i" -gt 100 ] && i=100
  notify "brightness-$i" "Brightness $b%" "$b"
fi
exit 0
