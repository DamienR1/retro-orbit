#!/usr/bin/env bash
# Retro Orbit — restart the bar and reload notification styles (SUPER+ALT+R, theme switches).
#   refresh.sh        → bar + swaync + close rofi
#   refresh.sh bar    → only the bar
HYPR="${XDG_CONFIG_HOME:-$HOME/.config}/hypr"
pkill -x waybar 2>/dev/null
for _ in 1 2 3 4 5 6 7 8 9 10; do pgrep -x waybar >/dev/null || break; sleep 0.1; done
setsid -f waybar -c "$HYPR/waybar/config" -s "$HYPR/waybar/style.css" >/dev/null 2>&1 </dev/null
[ "${1:-}" = bar ] && exit 0
pkill -x rofi 2>/dev/null
pgrep -x swaync >/dev/null && { timeout 3 swaync-client -R; timeout 3 swaync-client -rs; } >/dev/null 2>&1
exit 0
