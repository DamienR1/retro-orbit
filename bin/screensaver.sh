#!/usr/bin/env bash
# Retro Orbit — screensaver: the turning ASCII planet in a full-screen terminal (hypridle, after 5 idle minutes).
#   screensaver.sh       → start it, unless turned off (retro-orbit toggle screensaver)
#   screensaver.sh now   → start it anyway (menu → System → Screensaver)
#   screensaver.sh stop  → close it (hypridle does this on any input)
RD="${RETRO_DIR:-${XDG_CONFIG_HOME:-$HOME/.config}/retro-orbit}"
case "${1:-}" in
  stop) pkill -f "$RD/lib/screensaver.py"; exit 0 ;;
  now) ;;
  *) [ -f "$RD/.screensaver-off" ] && exit 0 ;;
esac
pgrep -f "$RD/lib/screensaver.py" >/dev/null && exit 0
t="$(cat "$RD/current" 2>/dev/null || echo orbit)"
exec kitty --class retro-screensaver --start-as=fullscreen -o font_size=9 -o cursor_shape=block \
  python3 "$RD/lib/screensaver.py" "$RD/themes/$t.palette" "$t"
