#!/usr/bin/env bash
# Retro Orbit 2.0: put KoolDots-era leftovers aside (they are kept in ~/.config/retro-orbit/kooldots-leftovers)
RD="${RETRO_DIR:-${XDG_CONFIG_HOME:-$HOME/.config}/retro-orbit}"
KEEP="$RD/kooldots-leftovers"
for f in .kooldots-tools-on config-wallpaper-effect.rasi.kooldots user_animations.lua.before opacity.before wallust wallust.log; do
  [ -e "$RD/$f" ] || continue
  mkdir -p "$KEEP"; mv "$RD/$f" "$KEEP/"
done
exit 0
