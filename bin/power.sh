#!/usr/bin/env bash
# Retro Orbit — power profiles (power-profiles-daemon): bar button, control center, menu
#   power.sh                       → JSON for the bar button (hidden when there's no power-profiles-daemon)
#   power.sh next                  → the next profile (power-saver → balanced → performance)
#   power.sh set <profile>         → power-saver | balanced | performance
#   power.sh pick                  → rofi menu
#   power.sh list | get
set -uo pipefail
have() { command -v powerprofilesctl >/dev/null 2>&1 && powerprofilesctl get >/dev/null 2>&1; }
profiles() { powerprofilesctl list 2>/dev/null | sed -n 's/^[ *]*\([a-z-]*\):$/\1/p' | sort -r | awk '{a[NR]=$0} END {for (i=1;i<=NR;i++) if (a[i]=="power-saver") print a[i]; for (i=1;i<=NR;i++) if (a[i]=="balanced") print a[i]; for (i=1;i<=NR;i++) if (a[i]=="performance") print a[i]}'; }
icon() { case "$1" in power-saver) echo "󰌪" ;; performance) echo "󱐋" ;; *) echo "󰗑" ;; esac; }
label() { case "$1" in power-saver) echo "Power saver" ;; performance) echo "Performance" ;; *) echo "Balanced" ;; esac; }
bar() { pkill -RTMIN+12 waybar 2>/dev/null || true; }
set_p() { powerprofilesctl set "$1" && bar && notify-send -a "Retro Orbit" -t 2000 "Retro Orbit" "Power: $(label "$1")" 2>/dev/null; }
case "${1:-status}" in
  status) if have; then p="$(powerprofilesctl get)"; printf '{"text":"%s","class":"%s","tooltip":"Power: %s (click: next)"}\n' "$(icon "$p")" "$p" "$(label "$p")"
          else echo '{"text":""}'; fi ;;
  get) have && powerprofilesctl get ;;
  list) have && profiles ;;
  next) have || exit 1; cur="$(powerprofilesctl get)"; mapfile -t ps < <(profiles)
        for i in "${!ps[@]}"; do [ "${ps[$i]}" = "$cur" ] && { set_p "${ps[$(( (i + 1) % ${#ps[@]} ))]}"; exit; }; done ;;
  set) have && [ -n "${2:-}" ] && set_p "$2" ;;
  pick) have || { notify-send -a "Retro Orbit" "Retro Orbit" "No power profiles (power-profiles-daemon isn't running)." 2>/dev/null; exit 1; }
        cfg="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/rofi/config.rasi"; cur="$(powerprofilesctl get)"; mapfile -t ps < <(profiles)
        c="$(for p in "${ps[@]}"; do m=""; [ "$p" = "$cur" ] && m="  ·  now"; echo "$(icon "$p")  $(label "$p")$m"; done \
             | rofi -dmenu -i -format i -p "Power profile" -l "${#ps[@]}" ${cfg:+-config "$cfg"})" || exit 0
        [[ "$c" =~ ^[0-9]+$ ]] && set_p "${ps[$c]}" ;;
  *) sed -n '3,8p' "$0" | sed 's/^# *//'; exit 1 ;;
esac
