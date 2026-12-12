#!/usr/bin/env bash
# Retro Orbit — night light with hyprsunset (SUPER+N, bar button).
#   nightlight.sh toggle | status      (status prints JSON for Waybar)
TEMP=4500
on() { pgrep -x hyprsunset >/dev/null; }
case "${1:-status}" in
  toggle) if on; then pkill -x hyprsunset; else setsid -f hyprsunset -t "$TEMP" >/dev/null 2>&1; fi
          sleep 0.2; pkill -RTMIN+9 waybar ;;
  status) if on; then printf '{"text":"󰖔","class":"on","tooltip":"Night light on (%sK)"}\n' "$TEMP"
          else printf '{"text":"󰖨","class":"off","tooltip":"Night light off"}\n'; fi ;;
  *) sed -n '3p' "$0"; exit 1 ;;
esac
