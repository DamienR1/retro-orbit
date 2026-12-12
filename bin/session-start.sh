#!/usr/bin/env bash
# Retro Orbit — runs once at login (hypr/retro/startup.lua): wallpaper daemon, bar, theme colors,
# and the optional daemons that are turned on (flag files in ~/.config/retro-orbit).
RD="${RETRO_DIR:-${XDG_CONFIG_HOME:-$HOME/.config}/retro-orbit}"

if command -v awww-daemon >/dev/null 2>&1; then pgrep -x awww-daemon >/dev/null || setsid -f awww-daemon >/dev/null 2>&1
elif command -v swww-daemon >/dev/null 2>&1; then pgrep -x swww-daemon >/dev/null || setsid -f swww-daemon >/dev/null 2>&1; fi
sleep 0.5

"$RD/bin/refresh.sh" bar
"$RD/retro-theme.sh" --startup   # wallpaper, borders, cursor, widgets, login chime

[ -f "$RD/.bar-autohide" ] && setsid -f "$RD/bar-autohide.sh" daemon >/dev/null 2>&1
[ -f "$RD/.live-enabled" ] && setsid -f "$RD/live-wallpaper.sh" daemon >/dev/null 2>&1
[ -f "$RD/.fuel-off" ] || setsid -f "$RD/fuel-alerts.sh" daemon >/dev/null 2>&1
exit 0
