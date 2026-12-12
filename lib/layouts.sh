#!/usr/bin/env bash
# Retro Orbit — sourced by retro-theme.sh; uses its globals (RETRO_DIR, HYPR) and render().
# The Retro bar-layout picker.

# ---- Bar layouts: four for the new age design, two for the retro design ----
LAYOUTS=("new-age|TOP-Retro-Orbit|Classic — one full-width bar"
         "new-age|TOP-Retro-Islands|Islands — three floating stickers"
         "new-age|TOP-Retro-Patches|Patches — every module its own patch"
         "new-age|TOP-Retro-Split|Split — slim strip on top, dock below"
         "retro|TOP-Retro-Btop|btop — one framed bar with meters"
         "retro|TOP-Retro-Panels|Panels — three square boxes")
design() { [ "$(cat "$RETRO_DIR/design" 2>/dev/null)" = retro ] && echo retro || echo new-age; }
default_layout() { [ "$(design)" = retro ] && echo TOP-Retro-Btop || echo TOP-Retro-Orbit; }
layout_fits() {  # layout_fits <config name>: is it one of the current design's layouts?
  local e; for e in "${LAYOUTS[@]}"; do [ "${e%%|*}" = "$(design)" ] && [ "$(cut -d'|' -f2 <<<"$e")" = "$1" ] && return 0; done; return 1
}
set_layout() {  # set_layout <config name>
  local cfg="$HYPR/waybar/configs/$1"
  [ -f "$cfg" ] || { echo "No such bar layout: $1"; return 1; }
  ln -sf "$cfg" "$HYPR/waybar/config"
  "$RETRO_DIR/bin/refresh.sh" bar
}
pick_layout() {
  local current menu="" e choice rofi_cfg=()
  [ -f "$HYPR/rofi/config.rasi" ] && rofi_cfg=(-config "$HYPR/rofi/config.rasi")
  current="$(basename "$(readlink "$HYPR/waybar/config" 2>/dev/null)")"
  for e in "${LAYOUTS[@]}"; do
    [ "${e%%|*}" = "$(design)" ] || continue   # only the current design's layouts
    e="${e#*|}"
    local mark=""; [ "${e%%|*}" = "$current" ] && mark="👉 "
    menu+="${mark}${e#*|}|${e%%|*}"$'\n'
  done
  choice="$(printf '%s' "$menu" | cut -d'|' -f1 | rofi -dmenu -i -p "Bar layout" "${rofi_cfg[@]}")" || return 0
  [ -n "$choice" ] || return 0
  set_layout "$(printf '%s' "$menu" | grep -F "${choice}|" | head -n1 | cut -d'|' -f2)"
}
