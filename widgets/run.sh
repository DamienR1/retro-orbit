#!/usr/bin/env bash
# Keep the desktop widgets and/or the blackout running while either is turned on
# (~/.config/retro-orbit/.widgets-on, .blackout-on); the flags are passed to the shell as env vars.
# KoolDots' Refresh.sh (run on every theme switch and by SUPER+ALT+R) does `pkill qs`, which
# kills every Quickshell including this one; the loop starts it again.
DIR="$(cd "$(dirname "$0")" && pwd)"
RD="$DIR/.."
exec 9>"${XDG_RUNTIME_DIR:-/tmp}/retro-widgets.lock"
flock -n 9 || exit 0                       # one supervisor at a time
while [ -f "$RD/.widgets-on" ] || [ -f "$RD/.blackout-on" ]; do
  start=$SECONDS
  w=0; b=0; [ -f "$RD/.widgets-on" ] && w=1; [ -f "$RD/.blackout-on" ] && b=1
  RETRO_WIDGETS=$w RETRO_BLACKOUT=$b qs -p "$DIR" >/dev/null 2>&1 9>&-
  if [ $((SECONDS - start)) -lt 5 ]; then sleep 5; else sleep 1; fi   # don't spin if qs keeps failing
done
"$DIR/bar.sh" shown                        # never leave Waybar hidden
