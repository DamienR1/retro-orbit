#!/usr/bin/env bash
# Retro Orbit — the one menu (SUPER+SPACE, bar ◐ button). Entries come from menu.tsv.
#   menu.sh [route]      → open at a route: root, appearance, toggles, capture, tools, install, remove, setup, system
RD="${RETRO_DIR:-${XDG_CONFIG_HOME:-$HOME/.config}/retro-orbit}"
RT="$RD/retro-theme.sh"; BIN="$RD/bin"
export RD RT BIN PATH="$BIN:$PATH"   # menu commands use these; retro-orbit also works before ~/.local/bin is on PATH
cfg="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/rofi/config.rasi"; [ -f "$cfg" ] || cfg=""
pkill -x rofi && exit 0
route="${1:-root}"

label_of() {  # label_of <label> <cmd> → what the row shows (toggles carry their state, submenus a ›)
  case "$2" in
    "retro-orbit toggle "*) printf '%s: %s' "$1" "$(retro-orbit toggle status "${2##* }")" ;;
    @*) printf '%s  ›' "$1" ;;
    *) printf '%s' "$1" ;;
  esac
}

while :; do
  entries="$(grep -v '^#' "$RD/menu.tsv" | awk -F'|' -v r="$route" '$1==r')"
  [ -n "$entries" ] || { echo "No menu route: $route"; exit 1; }
  labels=""; cmds=""
  while IFS='|' read -r _ label cmd; do
    labels+="$(label_of "$label" "$cmd")"$'\n'; cmds+="$cmd"$'\n'
  done <<< "$entries"
  lines="$(printf '%s' "$labels" | grep -c '')"
  if [ "$route" = root ]; then
    # every submenu entry too, under the first screen: typing finds a setting wherever it lives
    while IFS='|' read -r r label cmd; do
      [ "$r" = root ] && continue
      sec="$(grep -v '^#' "$RD/menu.tsv" | awk -F'|' -v r="@$r" '$1=="root" && $3==r {print $2}' | sed 's/^[^ ]* *//')"
      labels+="$(label_of "$label" "$cmd")   · ${sec:-$r}"$'\n'; cmds+="$cmd"$'\n'
    done < <(grep -v '^#' "$RD/menu.tsv" | grep -v '^$')
  else
    labels+="‹ Back"$'\n'; cmds+=$'\n'; lines=$((lines + 1))
  fi
  [ "$lines" -gt 14 ] && lines=14
  n="$(printf '%s' "$labels" | rofi -dmenu -i -format i -l "$lines" -p "Retro Orbit" ${cfg:+-config "$cfg"})" || exit 0
  [ -n "$n" ] || exit 0
  cmd="$(printf '%s' "$cmds" | sed -n "$((n + 1))p")"
  if [ -z "$cmd" ]; then route=root; continue; fi   # ‹ Back
  case "$cmd" in
    @*) route="${cmd#@}"; continue ;;
    *) setsid -f bash -c "$cmd" >/dev/null 2>&1; exit 0 ;;
  esac
done
