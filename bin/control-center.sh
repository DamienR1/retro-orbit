#!/usr/bin/env bash
# Retro Orbit — control center (the Arch button on the bar, SUPER+C) and workspace overview (SUPER+A)
#   control-center.sh [toggle]      → open or close the control center
#   control-center.sh overview      → open or close the workspace overview
#   control-center.sh state         → JSON the panel reads every 2 s
#   control-center.sh wifi|bt|dnd|night|idle|game   → flip one
#   control-center.sh vol <0-100> | bri <0-100> | mute | profile <name>
set -uo pipefail
RD="${RETRO_DIR:-${XDG_CONFIG_HOME:-$HOME/.config}/retro-orbit}"
P="$RD/panels"
RO="$RD/bin/retro-orbit"

panel() {  # panel <file>: a second press closes it
  local pat="qs -p $P/$1"
  if pgrep -f "$pat" >/dev/null; then pkill -f "$pat"; exit 0; fi
  command -v qs >/dev/null 2>&1 || { notify-send -a "Retro Orbit" "Retro Orbit" "Needs quickshell: sudo pacman -S quickshell" 2>/dev/null; exit 1; }
  [ -f "$P/Theme.qml" ] || "$RD/retro-theme.sh" --reapply >/dev/null 2>&1
  QS_NO_RELOAD_POPUP=1 setsid -f qs -p "$P/$1" >/dev/null 2>&1
}

b() { if "$@" >/dev/null 2>&1; then echo true; else echo false; fi; }
state() {
  local wifi=false ssid="" eth="" bt=null dnd night idle game vol=0 mute=false bri=-1 prof="" profs=""
  if command -v nmcli >/dev/null 2>&1; then
    [ "$(nmcli radio wifi 2>/dev/null)" = enabled ] && wifi=true
    ssid="$(nmcli -t -f active,ssid dev wifi 2>/dev/null | sed -n 's/^yes://p' | head -n1)"
    eth="$(nmcli -t -f type,state,connection dev 2>/dev/null | awk -F: '$1=="ethernet" && $2=="connected" {print $3; exit}')"
  fi
  # bluetoothctl waits forever when there's no controller: check sysfs first, and never wait long
  if command -v bluetoothctl >/dev/null 2>&1 && [ -n "$(ls /sys/class/bluetooth 2>/dev/null)" ]; then
    bt="$(b sh -c 'timeout 2 bluetoothctl show | grep -q "Powered: yes"')"
  fi
  dnd="$(b sh -c '[ "$(swaync-client -D 2>/dev/null)" = true ]')"
  night="$(b pgrep -x hyprsunset)"
  idle="$(b sh -c '! pgrep -x hypridle')"
  game="$(b test -f "$RD/.gamemode-on")"
  if command -v wpctl >/dev/null 2>&1; then
    local v; v="$(wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null)"
    vol="$(awk '{printf "%d", $2 * 100}' <<<"$v")"; [[ "$v" == *MUTED* ]] && mute=true
  fi
  if command -v brightnessctl >/dev/null 2>&1 && [ -n "$(ls /sys/class/backlight 2>/dev/null)" ]; then
    bri="$(brightnessctl -m 2>/dev/null | awk -F, '{gsub("%","",$4); print $4; exit}')"
  fi
  if command -v powerprofilesctl >/dev/null 2>&1; then
    prof="$(powerprofilesctl get 2>/dev/null)"; profs="$("$RD/bin/power.sh" list | paste -sd, -)"
  fi
  jq -nc --argjson wifi "$wifi" --arg ssid "$ssid" --arg eth "$eth" --argjson bt "$bt" --argjson dnd "$dnd" \
    --argjson night "$night" --argjson idle "$idle" --argjson game "$game" --argjson vol "${vol:-0}" --argjson mute "$mute" \
    --argjson bri "${bri:--1}" --arg prof "$prof" --arg profs "$profs" --arg user "$(id -un)" --arg host "$(cat /etc/hostname 2>/dev/null)" \
    --arg up "$(uptime -p 2>/dev/null | sed 's/^up //')" \
    '{wifi:$wifi, ssid:$ssid, eth:$eth, bt:$bt, dnd:$dnd, night:$night, idle:$idle, game:$game, vol:$vol, mute:$mute,
      bri:$bri, prof:$prof, profs:($profs|split(",")|map(select(.!=""))), user:$user, host:$host, up:$up}'
}

case "${1:-toggle}" in
  toggle)   panel control.qml ;;
  overview) panel overview.qml ;;
  state)    state ;;
  wifi)     if [ "$(nmcli radio wifi)" = enabled ]; then nmcli radio wifi off; else nmcli radio wifi on; fi ;;
  bt)       if timeout 2 bluetoothctl show | grep -q "Powered: yes"; then timeout 3 bluetoothctl power off; else timeout 3 bluetoothctl power on; fi >/dev/null ;;
  dnd)      "$RO" toggle dnd ;;
  night)    "$RO" toggle nightlight ;;
  idle)     "$RO" toggle idle ;;
  game)     "$RD/bin/gamemode.sh" toggle ;;
  vol)      wpctl set-volume @DEFAULT_AUDIO_SINK@ "$(( ${2:-50} ))%" ;;
  mute)     wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle ;;
  bri)      brightnessctl set "$(( ${2:-50} ))%" >/dev/null ;;
  profile)  "$RD/bin/power.sh" set "${2:-balanced}" ;;
  *) sed -n '3,8p' "$0" | sed 's/^# *//'; exit 1 ;;
esac
