#!/usr/bin/env bash
# Retro Orbit — the one menu (SUPER+SPACE, bar ◐ button). Entries come from menu.tsv.
#   menu.sh [route]      → open at a route: root, appearance, toggles, capture, tools, install, remove, setup, system
RD="${RETRO_DIR:-${XDG_CONFIG_HOME:-$HOME/.config}/retro-orbit}"
RT="$RD/retro-theme.sh"; BIN="$RD/bin"
export RD RT BIN PATH="$BIN:$PATH"   # menu commands use these; retro-orbit also works before ~/.local/bin is on PATH
cfg="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/rofi/config.rasi"; [ -f "$cfg" ] || cfg=""
pkill -x rofi && exit 0
route="${1:-root}"

while :; do
  entries="$(grep -v '^#' "$RD/menu.tsv" | awk -F'|' -v r="$route" '$1==r')"
  [ -n "$entries" ] || { echo "No menu route: $route"; exit 1; }
  labels=""
  while IFS='|' read -r _ label cmd; do
    case "$cmd" in
      "retro-orbit toggle "*) label="$label: $(retro-orbit toggle status "${cmd##* }")" ;;
      @*) label="$label  ›" ;;
    esac
    labels+="$label"$'\n'
  done <<< "$entries"
  [ "$route" = root ] || labels+="‹ Back"$'\n'
  lines="$(printf '%s' "$labels" | grep -c '')"; [ "$lines" -gt 14 ] && lines=14   # every entry visible, no scrolling
  n="$(printf '%s' "$labels" | rofi -dmenu -i -format i -l "$lines" -p "Retro Orbit" ${cfg:+-config "$cfg"})" || exit 0
  [ -n "$n" ] || exit 0
  cmd="$(printf '%s\n' "$entries" | sed -n "$((n + 1))p" | cut -d'|' -f3-)"
  if [ -z "$cmd" ]; then route=root; continue; fi   # ‹ Back
  case "$cmd" in
    @*) route="${cmd#@}"; continue ;;
    *) setsid -f bash -c "$cmd" >/dev/null 2>&1; exit 0 ;;
  esac
done
