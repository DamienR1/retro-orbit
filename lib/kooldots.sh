#!/usr/bin/env bash
# Retro Orbit — sourced by retro-theme.sh; uses its globals (RETRO_DIR, HYPR, CFG_HOME) and render().
# KoolDots tools that fight Retro Orbit, and the Retro bar-layout picker.

# ---- KoolDots theme tools that fight Retro Orbit ----
# Their keys are unbound (SUPER+W and SUPER+ALT+B open the Retro Orbit menus instead), their
# Quick Settings entries are hidden, and Rainbow Borders is switched off.
GUARD_START='-- >>> Retro Orbit: KoolDots theme tools turned off'
GUARD_END='-- <<< Retro Orbit: KoolDots theme tools turned off'
QS_HIDE=("Set SDDM Wallpaper" "Choose Kitty Terminal Theme" "Choose Ghostty Terminal Theme"
         "Choose Wlogout Theme" "Choose Wlogout Wallpaper" "Set Hyprlock Wallpaper"
         "Choose Hyprland Animations" "Choose Rofi Themes" "Rainbow Borders Mode")
kooldots_tools_off() {
  local uk="$HYPR/UserConfigs/user_keybinds.lua" qs="$HYPR/scripts/Kool_Quick_Settings.sh" l
  if [ -f "$uk" ]; then
    sed -i "/^$GUARD_START/,/^$GUARD_END/d" "$uk"
    cat >> "$uk" <<EOF
$GUARD_START (undo: retro-theme --kooldots-tools on)
unbind("SUPER", "T")             -- global wallust theme switcher
unbind("SUPER CTRL", "R")        -- rofi theme selector
unbind("SUPER CTRL SHIFT", "R")  -- rofi theme selector (modified)
unbind("SUPER CTRL", "K")        -- kitty theme selector
unbind("SUPER CTRL", "G")        -- ghostty theme selector
unbind("SUPER CTRL", "W")        -- wlogout theme selector
unbind("SUPER CTRL SHIFT", "W")  -- wlogout wallpaper selector
unbind("SUPER SHIFT", "B")       -- rainbow borders
unbind("SUPER CTRL", "B")        -- waybar styles menu
unbind("SUPER ALT", "B")         -- waybar layout menu (replaced below)
unbind("SUPER", "W")             -- wallpaper picker (replaced below)
unbind("SUPER SHIFT", "W")       -- wallpaper effects
unbind("CTRL ALT", "W")          -- random wallpaper
unbind("SUPER SHIFT", "A")       -- animations menu
bind("SUPER", "W", exec_cmd("\$HOME/.config/retro-orbit/retro-theme.sh"), { description = "Retro Orbit: themes" })
bind("SUPER ALT", "B", exec_cmd("\$HOME/.config/retro-orbit/retro-theme.sh --layout"), { description = "Retro Orbit: bar layout" })
unbind("SUPER", "D")             -- app launcher (replaced below)
bind("SUPER", "D", exec_cmd("\$HOME/.config/retro-orbit/launcher.sh"), { description = "Retro Orbit: app launcher" })
unbind("SUPER ALT", "V")         -- clipboard manager (replaced below)
bind("SUPER ALT", "V", exec_cmd("\$HOME/.config/retro-orbit/clipboard.sh"), { description = "Retro Orbit: clipboard history" })
-- Desktop widgets: hold Super to move (left-drag) and scale (right-drag) them on the grid
bind("", "SUPER_L", exec_cmd("qs -p \$HOME/.config/retro-orbit/widgets ipc call widgets edit true >/dev/null 2>&1"), { description = "Retro Orbit: widget edit mode", non_consuming = true, ignore_mods = true })
bind("", "SUPER_L", exec_cmd("qs -p \$HOME/.config/retro-orbit/widgets ipc call widgets edit false >/dev/null 2>&1"), { description = "Retro Orbit: widget edit mode off", non_consuming = true, ignore_mods = true, release = true })
$GUARD_END
EOF
  fi
  if [ -f "$qs" ]; then
    mkdir -p "$RETRO_DIR/originals"
    # keep an untouched copy (refreshed whenever KoolDots updates the script)
    grep -qx "Choose Rofi Themes" "$qs" && cp -f "$qs" "$RETRO_DIR/originals/Kool_Quick_Settings.sh"
    for l in "${QS_HIDE[@]}"; do sed -i "/^$l\$/d" "$qs"; done
  fi
  mkdir -p "$HYPR/UserScripts"
  echo disable > "$HYPR/UserScripts/rainbow-borders.mode"
  pkill -f 'UserScripts/RainbowBorders' 2>/dev/null || true
  rm -f "$RETRO_DIR/.kooldots-tools-on"
}
kooldots_tools_on() {
  local uk="$HYPR/UserConfigs/user_keybinds.lua" qs="$HYPR/scripts/Kool_Quick_Settings.sh"
  [ -f "$uk" ] && sed -i "/^$GUARD_START/,/^$GUARD_END/d" "$uk"
  [ -f "$RETRO_DIR/originals/Kool_Quick_Settings.sh" ] && [ -f "$qs" ] && cp -f "$RETRO_DIR/originals/Kool_Quick_Settings.sh" "$qs"
  touch "$RETRO_DIR/.kooldots-tools-on"   # install leaves them on from now on
}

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
  if [ -x "$HYPR/scripts/Refresh.sh" ]; then "$HYPR/scripts/Refresh.sh" >/dev/null 2>&1 &
  else pkill -x waybar; sleep 0.4; setsid -f waybar >/dev/null 2>&1 || true; fi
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
