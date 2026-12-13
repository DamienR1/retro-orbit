#!/usr/bin/env bash
# Retro Orbit — logout / power menu (CTRL+ALT+P). retro-theme copies the theme's layout + style into ~/.config/wlogout.
pkill -x wlogout && exit 0
cd "${XDG_CONFIG_HOME:-$HOME/.config}/wlogout" 2>/dev/null || true
# Top/bottom margins scale with the focused screen's height (in logical pixels), so the buttons keep their size
read -r w h < <(hyprctl -j monitors 2>/dev/null | jq -r '[.[] | select(.focused)][0] | "\(.width / .scale | floor) \(.height / .scale | floor)"' 2>/dev/null)
[[ "$w" =~ ^[0-9]+$ && "$h" =~ ^[0-9]+$ ]] || { w=1920; h=1080; }
m=$(( h * 22 / 100 ))             # 1080 → 237, 2160 at scale 2 → 237, 800 → 176
s=$(( (w - 6 * 240) / 2 )); (( s < 0 )) && s=0   # six 240 px buttons in the middle (the 200 px badges need the room)
exec wlogout --protocol layer-shell -b 6 -T "$m" -B "$m" -L "$s" -R "$s"
