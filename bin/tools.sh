#!/usr/bin/env bash
# Retro Orbit — small daily tools.
#   tools.sh reminder <minutes> "<message>" → a notification in <minutes>   (no arguments: ask in a menu)
#   tools.sh reminders | reminders-clear     → list / cancel the waiting reminders
#   tools.sh ocr                             → select an area; its text goes to the clipboard (tesseract)
#   tools.sh record [area|screen]            → start a screen recording, or stop the running one
#   tools.sh notice                          → the time, date, battery and weather as one notification
set -uo pipefail

RD="${RETRO_DIR:-${XDG_CONFIG_HOME:-$HOME/.config}/retro-orbit}"
cfg="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/rofi/config.rasi"; [ -f "$cfg" ] || cfg=""
note() { notify-send -a "Retro Orbit" "$@" 2>/dev/null || echo "$*"; }
ask()  { rofi -dmenu -p "$1" ${cfg:+-config "$cfg"} < /dev/null; }

reminder() {
  local min="${1:-}" msg="${2:-}"
  [ -n "$min" ] || min="$(ask "Remind me in (minutes)")" || exit 0
  [[ "$min" =~ ^[0-9]+$ ]] && [ "$min" -gt 0 ] || { note "Reminder: give the minutes as a number"; exit 1; }
  [ -n "$msg" ] || msg="$(ask "Reminder text")" || exit 0
  [ -n "$msg" ] || msg="Reminder"
  systemd-run --user --quiet --unit="retro-reminder-$(date +%s%N)" --description="$msg" --on-active="${min}m" \
    notify-send -a "Retro Orbit" -u critical "⏰ $msg" || { note "Couldn't set the reminder"; exit 1; }
  note "Reminder in $min min: $msg"
}

reminders() {  # "HH:MM  message" for each waiting reminder, soonest first
  local next unit
  systemctl --user list-timers --no-legend -o json 'retro-reminder-*' 2>/dev/null \
    | jq -r 'sort_by(.next)[] | "\(.next) \(.activates)"' | while read -r next unit; do
    printf '%s  %s\n' "$(date -d "@$((next / 1000000))" +%H:%M)" "$(systemctl --user show -P Description "$unit")"
  done
}

ocr() {
  command -v tesseract >/dev/null 2>&1 || { note "Text from the screen needs tesseract: sudo pacman -S tesseract tesseract-data-eng"; exit 1; }
  local geo text
  geo="$(slurp -d)" || exit 0
  text="$(grim -g "$geo" - | tesseract stdin stdout -l eng 2>/dev/null)"
  [ -n "${text//[[:space:]]/}" ] || { note "No text found in that area"; exit 0; }
  printf '%s' "$text" | wl-copy
  note "Text copied" "$(printf '%s' "$text" | head -c 120)"
}

record() {
  if pgrep -x wf-recorder >/dev/null; then pkill -INT -x wf-recorder; exit 0; fi   # the running one saves itself and notifies
  command -v wf-recorder >/dev/null 2>&1 || { note "Screen recording needs wf-recorder: sudo pacman -S wf-recorder"; exit 1; }
  local dir out geo=()
  dir="$(xdg-user-dir VIDEOS 2>/dev/null || echo "$HOME/Videos")/Recordings"; mkdir -p "$dir"
  out="$dir/Recording_$(date +%Y-%m-%d_%H-%M-%S).mp4"
  if [ "${1:-area}" = area ]; then g="$(slurp -d)" || exit 0; geo=(-g "$g"); fi
  note "Recording" "Stop: SUPER+CTRL+ALT+Print again (or menu → Capture → Stop recording)"
  setsid -f bash -c 'wf-recorder "$@" -f "$0" >/dev/null 2>&1; notify-send -a "Retro Orbit" "Recording saved" "$0"' "$out" "${geo[@]}"
}

notice() {
  local bat="" w
  for b in /sys/class/power_supply/BAT*; do [ -r "$b/capacity" ] && bat="Battery $(cat "$b/capacity")% ($(cat "$b/status" | tr 'A-Z' 'a-z'))"; done
  w="$(timeout 10 python3 "$RD/widgets/data.py" weather 2>/dev/null | jq -r 'if .error then .error else "\(.icon) \(.temp)° \(.label), feels \(.feels)° · \(.city)" end' 2>/dev/null)"
  note "$(date '+%-I:%M %p · %A %-d %B')" "$(printf '%s\n%s' "${w:-Weather unavailable}" "$bat" | sed '/^$/d')"
}

case "${1:-}" in
  reminder)        shift; reminder "$@" ;;
  reminders)       r="$(reminders)"; echo "${r:-No reminders}"; [ -t 0 ] || note "Reminders" "${r:-None waiting}" ;;   # menu: no terminal, so notify
  reminders-clear) systemctl --user stop 'retro-reminder-*.timer' 2>/dev/null; note "Reminders cleared" ;;
  ocr)             ocr ;;
  record)          record "${2:-area}" ;;
  notice)          notice ;;
  *) sed -n '3,8p' "$0" | sed 's/^# *//'; exit 1 ;;
esac
