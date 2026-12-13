#!/usr/bin/env bash
# Retro Orbit — animated wallpaper (optional, off by default): drifting stars on the new age design,
# the turning ASCII planet on the retro design
#
#   live-wallpaper.sh on       → turn it on (laptops: only while the charger is plugged in; desktops: always)
#   live-wallpaper.sh off      → turn it off (back to the still wallpaper)
#   live-wallpaper.sh toggle
#   live-wallpaper.sh status
#   live-wallpaper.sh sync     → start/stop/switch the video to match the setting, charger and theme
#   live-wallpaper.sh daemon   → (runs at login) checks the charger every few seconds
#
# The video plays on top of the normal wallpaper (mpvpaper on a layer above the awww wallpaper),
# so stopping it simply shows the still wallpaper again. The loops are premade and ship
# in wallpapers/live/: <theme>.mp4 (new age stars) and <theme>-ascii.mp4 (retro planet).

set -uo pipefail

RETRO_DIR="${RETRO_DIR:-${XDG_CONFIG_HOME:-$HOME/.config}/retro-orbit}"
LOOPS="$RETRO_DIR/wallpapers/live"
RUN="${XDG_RUNTIME_DIR:-/tmp}"
FLAG="$RETRO_DIR/.live-enabled"
STATE="$RETRO_DIR/current"
PS="${RETRO_POWER_SUPPLY:-/sys/class/power_supply}"

# bin/session-start.sh starts the watcher at login while the flag file exists
daemon_start() { pgrep -f 'retro-orbit/live-wallpaper.sh daemon' >/dev/null 2>&1 || setsid -f "$0" daemon >/dev/null 2>&1 </dev/null || true; }
daemon_stop() { pkill -f 'retro-orbit/live-wallpaper.sh daemon' 2>/dev/null || true; }

note() {
  if [ -z "${RETRO_QUIET:-}" ] && command -v notify-send >/dev/null 2>&1; then
    notify-send -a "Retro Orbit" "Retro Orbit" "$1" 2>/dev/null || true   # no notification daemon outside a session (setup from a tty)
  fi
  echo "$1"
}

on_charger() {
  local d has_batt=0 online=0
  for d in "$PS"/*; do
    [ -r "$d/type" ] || continue
    if [ "$(cat "$d/type")" = "Battery" ]; then has_batt=1
    elif [ "$(cat "$d/online" 2>/dev/null || echo 0)" = "1" ]; then online=1
    fi
  done
  [ "$has_batt" = 0 ] || [ "$online" = 1 ]
}

theme() { cat "$STATE" 2>/dev/null || echo orbit; }
# retro design: the ASCII planet turns; new age: stars drift. The loop's name carries the design.
retro() { [ "$(cat "$RETRO_DIR/design" 2>/dev/null)" = retro ]; }
loop_name() { if retro; then echo "$1-ascii"; else echo "$1"; fi; }
what() { if retro; then echo "Planet animation"; else echo "Drifting stars"; fi; }
# a loop plays only when the theme has one, no picked wallpaper replaces it, and game mode is off
playable() { [ -f "$LOOPS/$(loop_name "$1").mp4" ] && [ ! -f "$RETRO_DIR/wallpaper-$1.png" ] && [ ! -f "$RETRO_DIR/.gamemode-on" ]; }
running() { pgrep -f "mpvpaper.*retro-orbit/wallpapers/live/" >/dev/null 2>&1; }
running_theme() { pgrep -af "mpvpaper.*retro-orbit/wallpapers/live/" 2>/dev/null | sed -n 's|.*retro-orbit/wallpapers/live/\([a-z-]*\)\.mp4.*|\1|p' | head -n1; }
stop() {  # a paused mpvpaper (-p: windows cover it) ignores SIGTERM and would stay on top of the next loop
  local p="mpvpaper.*retro-orbit/wallpapers/live/" i
  pkill -f "$p" 2>/dev/null || return 0
  for i in 1 2 3 4 5; do running || return 0; sleep 0.1; done
  pkill -KILL -f "$p" 2>/dev/null || true
}

start() {  # start <theme>
  local t="$1" f
  if ! command -v mpvpaper >/dev/null 2>&1; then
    local h=yay; command -v yay >/dev/null 2>&1 || { command -v paru >/dev/null 2>&1 && h=paru; }
    note "$(what) needs mpvpaper (from the AUR). Install it with:  $h -S mpvpaper"; return 1
  fi
  f="$LOOPS/$(loop_name "$t").mp4"
  stop
  [ -f "$f" ] || { note "No animation for $t ($f is missing)"; return 1; }
  # 8>&- 9>&-: the player must not inherit (and so hold) the script's locks
  setsid -f mpvpaper -p -o "no-audio loop hwdec=auto load-scripts=no video-sync=display-resample" '*' "$f" >/dev/null 2>&1 8>&- 9>&-
}

sync() {
  exec 9>"$RUN/retro-orbit-live.lock"
  flock -w 2 9 || return 0          # another sync is busy
  if [ -f "$FLAG" ] && on_charger && playable "$(theme)"; then
    local t; t="$(theme)"
    if ! running || [ "$(running_theme)" != "$(loop_name "$t")" ]; then start "$t"; fi
  else
    running && stop
  fi
  exec 9>&-   # let go of the lock: the daemon calls this every 5 s and must not hold it in between
  return 0
}

case "${1:-status}" in
  on)     touch "$FLAG"
          on_charger && note "$(what) on." || note "$(what) on — it starts when the charger is plugged in."
          sync; [ -n "${WAYLAND_DISPLAY:-}" ] && daemon_start ;;
  off)    rm -f "$FLAG"; stop; daemon_stop; note "$(what) off." ;;
  toggle) if [ -f "$FLAG" ]; then "$0" off; else "$0" on; fi ;;
  sync)   sync ;;
  status) printf 'setting: %s  charger: %s  playing: %s\n' \
            "$([ -f "$FLAG" ] && echo on || echo off)" "$(on_charger && echo yes || echo no)" \
            "$(running && running_theme || echo no)" ;;
  daemon)
    exec 8>"$RUN/retro-orbit-live-daemon.lock"
    flock -n 8 || exit 0            # already running
    sleep 4                          # let the normal wallpaper come up first
    while :; do sync 8>&-; sleep 5; done ;;
  *) sed -n '3,10p' "$0"; exit 1 ;;
esac
