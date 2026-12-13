#!/usr/bin/env bash
# Retro Orbit — game mode (bar button, control center, retro-orbit toggle gamemode)
#   gamemode.sh on|off|toggle  → on: no animations, blur or shadows, animated wallpaper and widgets paused,
#                                power profile "performance" (when there is one); off: everything back
#   gamemode.sh status         → JSON for the bar button
set -uo pipefail
RD="${RETRO_DIR:-${XDG_CONFIG_HOME:-$HOME/.config}/retro-orbit}"
FLAG="$RD/.gamemode-on"
note() { notify-send -a "Retro Orbit" -t 2000 "Retro Orbit" "$1" 2>/dev/null; echo "$1"; }
bar() { pkill -RTMIN+11 waybar 2>/dev/null || true; }

on() {
  touch "$FLAG"
  hyprctl eval 'hl.config({ animations = { enabled = false }, decoration = { blur = { enabled = false }, shadow = { enabled = false } } })' >/dev/null 2>&1
  "$RD/live-wallpaper.sh" sync >/dev/null 2>&1   # stops the loop (it checks .gamemode-on)
  pkill -f 'retro-orbit/widgets/run.sh' 2>/dev/null; pkill -f 'qs -p .*retro-orbit/widgets' 2>/dev/null
  if command -v powerprofilesctl >/dev/null 2>&1 && powerprofilesctl list 2>/dev/null | grep -q 'performance:'; then
    powerprofilesctl get > "$RD/.gamemode-profile" 2>/dev/null; powerprofilesctl set performance 2>/dev/null
  fi
  bar; note "Game mode on: effects, animated wallpaper and widgets paused."
}
off() {
  rm -f "$FLAG"
  hyprctl reload >/dev/null 2>&1                 # animations, blur and shadows from the config files again
  "$RD/retro-theme.sh" --reapply >/dev/null 2>&1 # window borders (applied live, not only from files)
  "$RD/live-wallpaper.sh" sync >/dev/null 2>&1
  { [ -f "$RD/.widgets-on" ] || [ -f "$RD/.blackout-on" ]; } && command -v qs >/dev/null 2>&1 && setsid -f "$RD/widgets/run.sh" >/dev/null 2>&1
  [ -s "$RD/.gamemode-profile" ] && powerprofilesctl set "$(cat "$RD/.gamemode-profile")" 2>/dev/null; rm -f "$RD/.gamemode-profile"
  bar; note "Game mode off."
}
case "${1:-status}" in
  on) on ;; off) off ;;
  toggle) if [ -f "$FLAG" ]; then off; else on; fi ;;
  status) if [ -f "$FLAG" ]; then echo '{"text":"󰊴","class":"on","tooltip":"Game mode: on (click: off · right-click: power profile)"}'
          else echo '{"text":"󰊴","class":"off","tooltip":"Game mode: off (click: on · right-click: power profile)"}'; fi ;;
  *) sed -n '3,6p' "$0" | sed 's/^# *//'; exit 1 ;;
esac
