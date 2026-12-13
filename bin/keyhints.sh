#!/usr/bin/env bash
# Retro Orbit — searchable list of keybinds (SUPER+H), read from hyprctl.
hyprctl -j binds | jq -r '.[] |
  "\(.modmask as $m | [if ($m%2)==1 then "SHIFT" else empty end, if (($m/4|floor)%2)==1 then "CTRL" else empty end,
     if (($m/8|floor)%2)==1 then "ALT" else empty end, if (($m/64|floor)%2)==1 then "SUPER" else empty end] | join("+"))+\(.key)\t\(if (.description // "") != "" then .description else "\(.dispatcher) \(.arg // "")" end)"' \
  | column -t -s $'\t' | rofi -dmenu -i -p "Keybinds" -theme-str "window { width: 960px; } listview { lines: 14; }" -config "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/rofi/config.rasi" >/dev/null
