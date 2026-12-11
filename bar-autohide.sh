#!/usr/bin/env bash
# Retro Orbit — auto-hide the bar on empty workspaces (optional, off by default)
#
#   bar-autohide.sh on | off | toggle | status
#   bar-autohide.sh daemon   → (runs at login while it's on) hides the bar while the focused workspace
#                              has no windows, shows it again as soon as one opens or you switch to a busy one
set -uo pipefail

RETRO_DIR="${RETRO_DIR:-${XDG_CONFIG_HOME:-$HOME/.config}/retro-orbit}"
HYPR="${XDG_CONFIG_HOME:-$HOME/.config}/hypr"
FLAG="$RETRO_DIR/.bar-autohide"
RUN="${XDG_RUNTIME_DIR:-/tmp}"
ME='^(/usr/bin/)?bash .*retro-orbit/bar-autohide.sh daemon'   # matches the watcher, not shells that mention it

USTART="$HYPR/UserConfigs/user_startup.lua"
ENTRY='  "$HOME/.config/retro-orbit/bar-autohide.sh daemon", -- Retro Orbit: auto-hide bar'
startup_add() {
  [ -f "$USTART" ] && grep -q '^local startup_commands = {' "$USTART" || return 0
  grep -q 'bar-autohide.sh daemon' "$USTART" && return 0
  sed -i "0,/^local startup_commands = {/s||local startup_commands = {\n$ENTRY|" "$USTART"
}
startup_remove() { [ -f "$USTART" ] && sed -i '/bar-autohide\.sh daemon/d' "$USTART"; return 0; }
daemon_start() { pgrep -f "$ME" >/dev/null 2>&1 || setsid -f "$0" daemon >/dev/null 2>&1 </dev/null || true; }
daemon_stop() { pkill -f "$ME" 2>/dev/null || true; }   # the watcher shows the bar again as it exits

note() { command -v notify-send >/dev/null 2>&1 && notify-send -a "Retro Orbit" "Retro Orbit" "$1" 2>/dev/null; echo "$1"; }

# An earlier version made the bar float over windows; the bar keeps its own space again
exclusive_back() {
  local f changed=0
  for f in "$HYPR"/waybar/configs/*Retro-*; do
    [ -f "$f" ] && grep -q '"exclusive": *false' "$f" && { sed -i 's/"exclusive": *false/"exclusive": true/' "$f"; changed=1; }
  done
  [ "$changed" = 1 ] || return 0
  if [ -x "$HYPR/scripts/Refresh.sh" ]; then setsid -f "$HYPR/scripts/Refresh.sh" >/dev/null 2>&1 </dev/null
  else pkill -x waybar; sleep 0.4; setsid -f waybar -c "$HYPR/waybar/config" -s "$HYPR/waybar/style.css" >/dev/null 2>&1 </dev/null; fi
  return 0
}

empty_workspace() {  # focused workspace has no windows?
  hyprctl -j activeworkspace 2>/dev/null | grep -q '"windows": 0,'
}

daemon() {
  exec 8>"$RUN/retro-orbit-bar-autohide.lock"
  flock -n 8 || exit 0
  local pid="" shown=1 want p
  trap '[ "$shown" = 0 ] && [ -n "$pid" ] && kill -USR1 "$pid" 2>/dev/null; exit 0' TERM INT
  while [ -f "$FLAG" ]; do
    p="$(pgrep -x waybar | head -n1)"
    if [ -z "$p" ]; then sleep 1; continue; fi
    # a new bar (theme switch, Refresh.sh) starts visible; Hyprland can't report waybar's own hidden state
    if [ "$p" != "$pid" ]; then pid="$p"; shown=1; fi
    if empty_workspace; then want=0; else want=1; fi
    if [ "$want" != "$shown" ]; then kill -USR1 "$pid" 2>/dev/null && shown="$want"; fi
    sleep 0.3
  done
  [ "$shown" = 0 ] && kill -USR1 "$pid" 2>/dev/null   # leave the bar showing
}

case "${1:-status}" in
  on)     touch "$FLAG"; startup_add; exclusive_back
          [ -n "${WAYLAND_DISPLAY:-}" ] && daemon_start
          note "Bar auto-hide on — the bar hides on empty workspaces." ;;
  off)    rm -f "$FLAG"; startup_remove; daemon_stop; note "Bar auto-hide off." ;;
  toggle) if [ -f "$FLAG" ]; then "$0" off; else "$0" on; fi ;;
  apply)  exit 0 ;;   # kept for retro-theme.sh: nothing to change in the bar configs any more
  daemon) daemon ;;
  status) echo "auto-hide: $([ -f "$FLAG" ] && echo on || echo off)  watcher: $(pgrep -f "$ME" >/dev/null && echo running || echo stopped)" ;;
  *) sed -n '3,6p' "$0"; exit 1 ;;
esac
