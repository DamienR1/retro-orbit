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
#   live-wallpaper.sh render [theme] → build a theme's loop now (for the current design)
#
# The video plays on top of the normal wallpaper (same as KoolDots' video wallpapers),
# so stopping it simply shows the still wallpaper again. Each theme's loop is built once
# on this computer from small layer images and kept in ~/.cache/retro-orbit/live.

set -uo pipefail

RETRO_DIR="${RETRO_DIR:-${XDG_CONFIG_HOME:-$HOME/.config}/retro-orbit}"
CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/retro-orbit/live"
RUN="${XDG_RUNTIME_DIR:-/tmp}"
FLAG="$RETRO_DIR/.live-enabled"
STATE="$RETRO_DIR/current"
PS="${RETRO_POWER_SUPPLY:-/sys/class/power_supply}"
FPS=30     # divides evenly into a 60 Hz screen, so every frame is shown for the same time
VER=2      # bump when the look of the loop changes, so old loops get rebuilt

USTART="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserConfigs/user_startup.lua"
ENTRY='  "$HOME/.config/retro-orbit/live-wallpaper.sh daemon", -- Retro Orbit: drifting stars'
startup_add() {  # run the watcher at login only while the stars are on
  [ -f "$USTART" ] && grep -q '^local startup_commands = {' "$USTART" || return 0
  grep -q 'live-wallpaper.sh daemon' "$USTART" && return 0
  sed -i "0,/^local startup_commands = {/s||local startup_commands = {\n$ENTRY|" "$USTART"
}
startup_remove() { [ -f "$USTART" ] && sed -i '/live-wallpaper\.sh daemon/d' "$USTART"; return 0; }
daemon_start() { pgrep -f 'retro-orbit/live-wallpaper.sh daemon' >/dev/null 2>&1 || setsid -f "$0" daemon >/dev/null 2>&1 </dev/null || true; }
daemon_stop() { pkill -f 'retro-orbit/live-wallpaper.sh daemon' 2>/dev/null || true; }

note() {
  if [ -z "${RETRO_QUIET:-}" ] && command -v notify-send >/dev/null 2>&1; then
    notify-send -a "Retro Orbit" "Retro Orbit" "$1" || true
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
running() { pgrep -f "mpvpaper.*retro-orbit/live/" >/dev/null 2>&1; }
running_theme() { pgrep -af "mpvpaper.*retro-orbit/live/" 2>/dev/null | sed -n 's|.*retro-orbit/live/\([a-z-]*\)-v[0-9]*\.mp4.*|\1|p' | head -n1; }
stop() { pkill -f "mpvpaper.*retro-orbit/live/" 2>/dev/null || true; }

render() {  # render <theme>
  local t="$1" L="$RETRO_DIR/wallpapers/live/$1" out="$CACHE/$(loop_name "$1")-v$VER.mp4" tmp
  [ -f "$out" ] && return 0
  if retro; then render_ascii "$t" "$out"; return; fi
  [ -f "$L/bg.png" ] || { echo "No star layers for '$t'"; return 1; }
  command -v ffmpeg >/dev/null 2>&1 || { note "Drifting stars need ffmpeg: sudo pacman -S ffmpeg"; return 1; }
  mkdir -p "$CACHE"; tmp="$CACHE/.$t.$$.mp4"
  local w; w="$(ffprobe -v error -select_streams v -show_entries stream=width -of csv=p=0 "$L/bg.png" 2>/dev/null || echo 1920)"
  # Whole-pixel steps every frame (far 1 px, near 2 px) = perfectly even motion, no jitter.
  # The far layer crosses one screen width per loop, so the loop is w frames long.
  # each layer is decoded once and repeated in memory (loop filter), then stacked in full RGB:
  # yuv420 overlays snap to even pixels, which made the stars hop 2 px every other frame
  local rep="loop=loop=-1:size=1,fps=$FPS,setpts=N/$FPS/TB"
  nice -n 10 ffmpeg -v error -y -i "$L/bg.png" -i "$L/far.png" -i "$L/near.png" -i "$L/fg.png" \
    -filter_complex "[0]$rep,format=gbrp[s0];[1]$rep[s1];[2]$rep[s2];[3]$rep[s3];[s0][s1]overlay=x='-mod(n,$w)':y=0:format=gbrp[a];[a][s2]overlay=x='-mod(2*n,$w)':y=0:format=gbrp[b];[b][s3]overlay=0:0:format=gbrp,format=yuv420p[v]" \
    -map "[v]" -frames:v "$w" -c:v libx264 -preset veryfast -crf 24 -tune stillimage -movflags +faststart "$tmp" \
    && mv -f "$tmp" "$out" || { rm -f "$tmp"; return 1; }
}

render_ascii() {  # render_ascii <theme> <out>: one full turn of the ASCII planet, 160 frames at 120 ms
  local t="$1" out="$2" frames tmp
  command -v ffmpeg >/dev/null 2>&1 || { note "The planet animation needs ffmpeg: sudo pacman -S ffmpeg"; return 1; }
  command -v rsvg-convert >/dev/null 2>&1 || { note "The planet animation needs rsvg-convert: sudo pacman -S librsvg"; return 1; }
  [ -f "$RETRO_DIR/themes/$t.palette" ] || { echo "No theme '$t'"; return 1; }
  mkdir -p "$CACHE"; frames="$(mktemp -d "$CACHE/.frames.XXXXXX")"; tmp="$CACHE/.$t.$$.mp4"
  nice -n 10 python3 "$RETRO_DIR/lib/ascii_planet_loop.py" "$RETRO_DIR/themes/$t.palette" "$t" "$frames" 160 \
    && nice -n 10 ffmpeg -v error -y -framerate 25/3 -i "$frames/%04d.png" -c:v libx264 -preset veryfast -crf 22 \
         -tune stillimage -pix_fmt yuv420p -movflags +faststart "$tmp" \
    && mv -f "$tmp" "$out"
  local rc=$?; rm -rf "$frames" "$tmp"; return $rc
}

start() {  # start <theme>
  local t="$1"
  if ! command -v mpvpaper >/dev/null 2>&1; then
    local h=yay; command -v yay >/dev/null 2>&1 || { command -v paru >/dev/null 2>&1 && h=paru; }
    note "$(what) needs mpvpaper (from the AUR). Install it with:  $h -S mpvpaper"; return 1
  fi
  local f="$CACHE/$(loop_name "$t")-v$VER.mp4"
  if [ ! -f "$f" ]; then
    note "Building the $(what | tr 'A-Z' 'a-z') loop for this theme (a minute or two, only the first time)…"
    render "$t" || { note "Couldn't build the loop for $t"; return 1; }
  fi
  stop
  # 8>&- 9>&-: the player must not inherit (and so hold) the script's locks
  setsid -f mpvpaper -p -o "no-audio loop hwdec=auto load-scripts=no video-sync=display-resample" '*' "$f" >/dev/null 2>&1 8>&- 9>&-
}

sync() {
  exec 9>"$RUN/retro-orbit-live.lock"
  flock -w 2 9 || return 0          # another sync is busy (e.g. building a loop)
  if [ -f "$FLAG" ] && on_charger; then
    local t; t="$(theme)"
    if ! running || [ "$(running_theme)" != "$(loop_name "$t")" ]; then start "$t"; fi
  else
    running && stop
  fi
  return 0
}

case "${1:-status}" in
  on)     touch "$FLAG"; startup_add
          on_charger && note "$(what) on." || note "$(what) on — it starts when the charger is plugged in."
          sync; [ -n "${WAYLAND_DISPLAY:-}" ] && daemon_start ;;
  off)    rm -f "$FLAG"; startup_remove; stop; daemon_stop; note "$(what) off." ;;
  toggle) if [ -f "$FLAG" ]; then "$0" off; else "$0" on; fi ;;
  sync)   sync ;;
  render) render "${2:-$(theme)}" && echo "Built $CACHE/$(loop_name "${2:-$(theme)}")-v$VER.mp4" ;;
  status) printf 'setting: %s  charger: %s  playing: %s\n' \
            "$([ -f "$FLAG" ] && echo on || echo off)" "$(on_charger && echo yes || echo no)" \
            "$(running && running_theme || echo no)" ;;
  daemon)
    exec 8>"$RUN/retro-orbit-live-daemon.lock"
    flock -n 8 || exit 0            # already running
    sleep 4                          # let the normal wallpaper come up first
    while :; do sync; sleep 5; done ;;
  *) sed -n '3,10p' "$0"; exit 1 ;;
esac
