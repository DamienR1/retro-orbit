#!/usr/bin/env bash
# bar.sh shown|hidden — show or hide Waybar (every bar). Waybar's SIGUSR1 only toggles,
# so remember what we last asked for, per Waybar process: a restarted Waybar starts shown.
want="${1:-shown}"
case "$want" in shown|hidden) ;; *) echo "usage: bar.sh shown|hidden" >&2; exit 1 ;; esac
pid="$(pgrep -x waybar | head -n1)" || exit 0
state="${XDG_RUNTIME_DIR:-/tmp}/retro-widgets-bar"
read -r spid cur 2>/dev/null < "$state" || true
[ "$spid" = "$pid" ] || cur=shown
[ "$cur" = "$want" ] && exit 0
pkill -SIGUSR1 -x waybar
echo "$pid $want" > "$state"
