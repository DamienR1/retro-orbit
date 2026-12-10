#!/usr/bin/env bash
# Keep the desktop widgets running while they're turned on (~/.config/retro-orbit/.widgets-on).
# KoolDots' Refresh.sh (run on every theme switch and by SUPER+ALT+R) does `pkill qs`, which
# kills every Quickshell including this one; the loop starts it again.
DIR="$(cd "$(dirname "$0")" && pwd)"
FLAG="$DIR/../.widgets-on"
exec 9>"${XDG_RUNTIME_DIR:-/tmp}/retro-widgets.lock"
flock -n 9 || exit 0                       # one supervisor at a time
while [ -f "$FLAG" ]; do
  start=$SECONDS
  qs -p "$DIR" >/dev/null 2>&1 9>&-
  if [ $((SECONDS - start)) -lt 5 ]; then sleep 5; else sleep 1; fi   # don't spin if qs keeps failing
done
"$DIR/bar.sh" shown                        # never leave Waybar hidden
