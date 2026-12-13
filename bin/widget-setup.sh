#!/usr/bin/env bash
# Retro Orbit — set up the desktop widgets' data (SUPER+SPACE → Setup).
#   widget-setup.sh location   → search a city: the weather card and the ISS card ("home") use it
#   widget-setup.sh calendar   → paste your private iCal link for the calendar card (or remove it)
# Location search: Open-Meteo's geocoding (the same service the weather card already uses).
set -uo pipefail

RD="${RETRO_DIR:-${XDG_CONFIG_HOME:-$HOME/.config}/retro-orbit}"
WX="${XDG_CONFIG_HOME:-$HOME/.config}/waybar-weather"
cfg="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/rofi/config.rasi"; [ -f "$cfg" ] || cfg=""
note() { notify-send -a "Retro Orbit" "$@" 2>/dev/null; printf '%s\n' "$*"; }
ask() {  # ask <prompt> [rows…] → the typed or picked text
  local p="$1"; shift
  { [ $# -eq 0 ] || printf '%s\n' "$@"; } | rofi -dmenu -i -p "$p" -l "$#" ${cfg:+-config "$cfg"}
}
widgets_reload() { pkill -f 'qs -p .*retro-orbit/widgets' 2>/dev/null || true; }   # the supervisor starts it again

location() {
  local q json n rows i pick lat lon name units cur auto="${1:-}"
  cur="$(head -n1 "$WX/cityname.txt" 2>/dev/null)"
  # location "<city>": no questions (setup.sh, from the installer): first match, units from the country
  if [ -n "$auto" ]; then q="$auto"; else q="$(ask "City${cur:+ (now: $cur)}")" || exit 0; fi
  [ -n "$q" ] || exit 0
  json="$(curl -fsS --max-time 10 -G https://geocoding-api.open-meteo.com/v1/search \
            --data-urlencode "name=$q" -d count=8 -d language=en -d format=json)" \
    || { note "Location" "Couldn't reach the place search. Check the internet connection."; exit 1; }
  n="$(jq '.results | length' <<<"$json" 2>/dev/null)"; [[ "$n" =~ ^[0-9]+$ ]] || n=0
  [ "$n" -gt 0 ] || { note "Location" "No place called \"$q\" found."; exit 1; }
  mapfile -t rows < <(jq -r '.results[] | [.name, .admin1, .country] | map(select(. != null and . != "")) | join(", ")' <<<"$json")
  if [ -n "$auto" ]; then pick=0
  else pick="$(printf '%s\n' "${rows[@]}" | rofi -dmenu -i -format i -p "Which one" -l "$n" ${cfg:+-config "$cfg"})" || exit 0; fi
  [[ "$pick" =~ ^[0-9]+$ ]] || exit 0
  lat="$(jq -r ".results[$pick].latitude" <<<"$json")"; lon="$(jq -r ".results[$pick].longitude" <<<"$json")"
  name="$(jq -r ".results[$pick] | [.name, .admin1] | map(select(. != null and . != \"\")) | join(\", \")" <<<"$json")"   # card header: "Hermiston, Oregon"
  if [ -n "$auto" ]; then   # the US, Liberia and Myanmar use °F
    case "$(jq -r ".results[0].country_code" <<<"$json")" in US|LR|MM) units="°F" ;; *) units="°C" ;; esac
  else units="$(ask "Units" "°F, mph" "°C, km/h")" || exit 0; fi
  mkdir -p "$WX"
  printf '%s,%s\n' "$lat" "$lon" > "$WX/geolocation.txt"
  printf '%s\n' "$name" > "$WX/cityname.txt"
  # waybar-weather's own config: only the units line is ours
  touch "$WX/config.toml"; sed -i '/^[[:space:]]*units[[:space:]]*=/d' "$WX/config.toml"
  case "$units" in "°F"*) echo 'units = "imperial"' >> "$WX/config.toml" ;; *) echo 'units = "metric"' >> "$WX/config.toml" ;; esac
  widgets_reload
  note "Location set" "$name — weather and the ISS card use it."
}

calendar() {
  local url ics rows=()
  [ -f "$RD/calendar.url" ] && rows+=("Remove the calendar link")
  if [ -n "${1:-}" ]; then url="$1"; else url="$(ask "iCal link (Google: Settings → your calendar → Secret address in iCal format)" "${rows[@]}")" || exit 0; fi
  if [ "$url" = "Remove the calendar link" ]; then "$RD/retro-theme.sh" --calendar off >/dev/null; note "Calendar" "Link removed."; exit 0; fi
  url="${url//[[:space:]]/}"; [ -n "$url" ] || exit 0
  case "$url" in
    webcal://*) url="https://${url#webcal://}" ;;   # Apple/Outlook links: the same address over https
    https://*|http://*) ;;
    *) note "Calendar" "That isn't a link. Paste the address that starts with https:// or webcal://"; exit 1 ;;
  esac
  # whole download, not "| head": with pipefail, curl's error when head closes the pipe fails the check
  ics="$(curl -fsSL --max-time 20 "$url" 2>/dev/null)"; grep -q 'BEGIN:VCALENDAR' <<<"$ics" \
    || { note "Calendar" "That link didn't return a calendar (.ics). Nothing changed."; exit 1; }
  "$RD/retro-theme.sh" --calendar "$url" >/dev/null
  note "Calendar linked" "The calendar card shows your next events (refreshes every 10 minutes)."
}

case "${1:-}" in
  location) location "${2:-}" ;;
  calendar) calendar "${2:-}" ;;
  *) sed -n '3,4p' "$0" | sed 's/^# *//'; exit 1 ;;
esac
