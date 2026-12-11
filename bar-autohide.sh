#!/usr/bin/env bash
# Retro Orbit — auto-hide the bar (optional, off by default)
#
#   bar-autohide.sh on | off | toggle | status
#   bar-autohide.sh daemon   → (runs at login while it's on) shows the bar while the pointer touches
#                              the top edge of a screen, hides it again once the pointer moves away
#
# While it's on the bar floats over windows (not exclusive), so windows don't jump when it shows.
set -uo pipefail

RETRO_DIR="${RETRO_DIR:-${XDG_CONFIG_HOME:-$HOME/.config}/retro-orbit}"
HYPR="${XDG_CONFIG_HOME:-$HOME/.config}/hypr"
FLAG="$RETRO_DIR/.bar-autohide"
RUN="${XDG_RUNTIME_DIR:-/tmp}"
SHOW_PX=3      # pointer this close to the top edge shows the bar
HIDE_PX=70     # …and this far below it hides the bar again

USTART="$HYPR/UserConfigs/user_startup.lua"
ENTRY='  "$HOME/.config/retro-orbit/bar-autohide.sh daemon", -- Retro Orbit: auto-hide bar'
startup_add() {
  [ -f "$USTART" ] && grep -q '^local startup_commands = {' "$USTART" || return 0
  grep -q 'bar-autohide.sh daemon' "$USTART" && return 0
  sed -i "0,/^local startup_commands = {/s||local startup_commands = {\n$ENTRY|" "$USTART"
}
startup_remove() { [ -f "$USTART" ] && sed -i '/bar-autohide\.sh daemon/d' "$USTART"; return 0; }
daemon_start() { pgrep -f '^(/usr/bin/)?bash .*retro-orbit/bar-autohide.sh daemon' >/dev/null 2>&1 || setsid -f "$0" daemon >/dev/null 2>&1 </dev/null || true; }
daemon_stop() { pkill -f '^(/usr/bin/)?bash .*retro-orbit/bar-autohide.sh daemon' 2>/dev/null || true; }

note() { command -v notify-send >/dev/null 2>&1 && notify-send -a "Retro Orbit" "Retro Orbit" "$1" 2>/dev/null; echo "$1"; }

# floating (not exclusive) bar while auto-hide is on; retro-theme.sh calls this after it rewrites the configs
exclusive() {  # exclusive true|false
  local f
  for f in "$HYPR"/waybar/configs/*Retro-*; do
    [ -f "$f" ] && sed -i "s/\"exclusive\": *\(true\|false\)/\"exclusive\": $1/" "$f"
  done
}
restart_bar() {
  if [ -x "$HYPR/scripts/Refresh.sh" ]; then "$HYPR/scripts/Refresh.sh" >/dev/null 2>&1 &
  else pkill -x waybar; sleep 0.4; setsid -f waybar >/dev/null 2>&1 || true; fi
}

daemon() {
  exec 8>"$RUN/retro-orbit-bar-autohide.lock"
  flock -n 8 || exit 0
  local pid="" shown=1 mons="" n=0 x y top
  while [ -f "$FLAG" ]; do
    local p; p="$(pgrep -x waybar | head -n1)"
    if [ -z "$p" ]; then sleep 1; continue; fi
    # a new bar (theme switch, Refresh.sh) always starts visible; Hyprland can't tell us whether
    # waybar is hidden (its layer stays listed), so the state is tracked here
    if [ "$p" != "$pid" ]; then pid="$p"; shown=1; fi
    # monitor tops (x, width, y) every ~5 s
    if [ $((n % 25)) -eq 0 ]; then
      mons="$(hyprctl -j monitors 2>/dev/null | python3 -c 'import json,sys; [print(m["x"], round(m["width"] / m["scale"]), m["y"]) for m in json.load(sys.stdin)]' 2>/dev/null)"
    fi
    n=$((n + 1))
    read -r x y < <(hyprctl cursorpos 2>/dev/null | tr -d ',')
    top=0
    while read -r mx mw my; do
      [ -n "$mx" ] && [ "${x:-0}" -ge "$mx" ] && [ "${x:-0}" -lt $((mx + mw)) ] && top="$my"
    done <<<"$mons"
    local dy=$(( ${y:-999} - top ))
    if [ "$shown" = 0 ] && [ "$dy" -le "$SHOW_PX" ]; then kill -USR1 "$pid" 2>/dev/null; shown=1
    elif [ "$shown" = 1 ] && [ "$dy" -gt "$HIDE_PX" ]; then kill -USR1 "$pid" 2>/dev/null; shown=0
    fi
    sleep 0.2
  done
  [ "$shown" = 0 ] && [ -n "$pid" ] && kill -USR1 "$pid" 2>/dev/null   # leave the bar showing
}

case "${1:-status}" in
  # Start the watcher and say so *before* restarting the bar: from the ◐ menu this script is a child of
  # waybar, and restarting waybar ends it. The watcher runs in its own session and follows the new bar.
  on)     touch "$FLAG"; startup_add; exclusive false
          [ -n "${WAYLAND_DISPLAY:-}" ] && daemon_start
          note "Bar auto-hide on — touch the top edge of the screen to show it."
          restart_bar ;;
  off)    rm -f "$FLAG"; startup_remove; daemon_stop; exclusive true; note "Bar auto-hide off."; restart_bar ;;
  toggle) if [ -f "$FLAG" ]; then "$0" off; else "$0" on; fi ;;
  apply)  [ -f "$FLAG" ] && exclusive false || true ;;   # after configs are re-rendered
  daemon) daemon ;;
  status) echo "auto-hide: $([ -f "$FLAG" ] && echo on || echo off)  watcher: $(pgrep -f '^(/usr/bin/)?bash .*retro-orbit/bar-autohide.sh daemon' >/dev/null && echo running || echo stopped)" ;;
  *) sed -n '3,6p' "$0"; exit 1 ;;
esac
