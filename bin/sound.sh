#!/usr/bin/env bash
# Retro Orbit — play a UI sound unless sound effects are off:  sound.sh volume|screenshot|error|…
RD="${RETRO_DIR:-${XDG_CONFIG_HOME:-$HOME/.config}/retro-orbit}"
[ -f "$RD/.sounds-off" ] && exit 0
f="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/sounds/$1.ogg"
[ -f "$f" ] || f="$RD/extras/sounds/$1.ogg"
[ -f "$f" ] || exit 0
{ command -v pw-play >/dev/null && exec pw-play "$f"; } || { command -v paplay >/dev/null && exec paplay "$f"; }
