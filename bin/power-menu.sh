#!/usr/bin/env bash
# Retro Orbit — logout / power menu (CTRL+ALT+P). retro-theme copies the theme's layout + style into ~/.config/wlogout.
pkill -x wlogout && exit 0
cd "${XDG_CONFIG_HOME:-$HOME/.config}/wlogout" 2>/dev/null || true
exec wlogout --protocol layer-shell -b 5 -T 400 -B 400
