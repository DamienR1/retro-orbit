#!/usr/bin/env bash
# Retro Orbit app launcher (SUPER+D, the bar's Arch button): the Mission Control
# grid theme on top of the Retro Orbit rofi config. Falls back to the list theme
# if the grid theme has not been rendered yet.
pkill rofi || true
theme="$HOME/.config/hypr/rofi/retro-launcher.rasi"
args=(-show drun -modi drun,run,window -config "$HOME/.config/hypr/rofi/config.rasi")
[ -f "$theme" ] && args+=(-theme "$theme")
exec rofi "${args[@]}"
