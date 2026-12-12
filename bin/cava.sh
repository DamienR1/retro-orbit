#!/usr/bin/env bash
# Retro Orbit — tiny audio visualizer for the bar (custom/cava_mviz). Needs cava.
command -v cava >/dev/null || exit 0
bars="▁▂▃▄▅▆▇█"
cfg="$(mktemp "${XDG_RUNTIME_DIR:-/tmp}/retro-cava.XXXXXX")"
trap 'rm -f "$cfg"; pkill -P $$' EXIT INT TERM
printf '[general]\nframerate = 30\nbars = 10\n[input]\nmethod = pipewire\n[output]\nmethod = raw\nraw_target = /dev/stdout\ndata_format = ascii\nascii_max_range = 7\n' > "$cfg"
dict="s/;//g"; for i in 0 1 2 3 4 5 6 7; do dict+=";s/$i/${bars:$i:1}/g"; done
cava -p "$cfg" | sed -u "$dict"
