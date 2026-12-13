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

# Spotify / Discord / Steam picked in setup: theme each after its first run (bin/app-mods.sh)
ls "$RD"/.pending-* >/dev/null 2>&1 && setsid -f "$RD/bin/app-mods.sh" watch >/dev/null 2>&1

# A minute in: say so when a newer Retro Orbit is out (retro-orbit update)
setsid -f bash -c 'sleep 60; v="$("$0/bin/update.sh" check)" && notify-send -a "Retro Orbit" "Retro Orbit $v is out" "Update: SUPER+SPACE → Update, or run: retro-orbit update"' "$RD" >/dev/null 2>&1

# First login: a few hints, once
if [ ! -f "$RD/.welcomed" ]; then
  touch "$RD/.welcomed"
  ai=""; for c in claude hermes codex gemini opencode aider; do command -v "$c" >/dev/null 2>&1 && ai+="$c "; done
  setsid -f bash -c 'sleep 6
    notify-send -a "Retro Orbit" -t 12000 "Welcome aboard" "SUPER+SPACE: the Retro Orbit menu\nSUPER+H: every keybind\nSUPER+D: apps"
    [ -n "$0" ] && notify-send -a "Retro Orbit" -t 12000 "Your AI tools" "Run in a terminal (SUPER+Return): $0\nEach one signs in the first time."' "${ai% }" >/dev/null 2>&1
fi
exit 0
