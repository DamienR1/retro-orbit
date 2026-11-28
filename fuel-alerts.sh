#!/usr/bin/env bash
# Retro Orbit — "fuel" alerts for the battery
#
#   fuel-alerts.sh daemon   → (runs at login) watches the battery every few seconds
#   fuel-alerts.sh test     → show and play all three alerts now
#   fuel-alerts.sh off|on   → turn the alerts off / back on
#   fuel-alerts.sh status
#
# 50% (on battery) → "Fuel at half" soft chirp
# 20% (on battery) → "Fuel low" caution beep
# 10% (on battery) → "Fuel critical" master alarm (stays on screen until dismissed)
# charger plugged in → "Docked" chime
# Each warning fires once per discharge; plugging in resets them.
# Fuel alerts always pop up and always play their sound, even in Do Not Disturb.

set -uo pipefail

RETRO_DIR="${RETRO_DIR:-${XDG_CONFIG_HOME:-$HOME/.config}/retro-orbit}"
RUN="${XDG_RUNTIME_DIR:-/tmp}"
PS="${RETRO_POWER_SUPPLY:-/sys/class/power_supply}"
OFF="$RETRO_DIR/.fuel-off"
SND="$RETRO_DIR/extras/sounds"
HALF=50
LOW=20
CRIT=10

# ---------- battery readings ----------
read_power() {  # sets PCT (0-100), CHARGER (1/0), MINS (minutes left on battery, or empty); returns 1 if no battery
  local d now=0 full=0 rate=0 cap_sum=0 n=0 v
  CHARGER=0; MINS=""
  for d in "$PS"/*; do
    [ -r "$d/type" ] || continue
    if [ "$(cat "$d/type")" = "Battery" ]; then
      [ "$(cat "$d/present" 2>/dev/null || echo 1)" = "1" ] || continue
      n=$((n + 1))
      v="$(cat "$d/capacity" 2>/dev/null || echo 0)"; cap_sum=$((cap_sum + v))
      if [ -r "$d/energy_now" ]; then
        now=$((now + $(cat "$d/energy_now"))); full=$((full + $(cat "$d/energy_full" 2>/dev/null || echo 0)))
        rate=$((rate + $(cat "$d/power_now" 2>/dev/null || echo 0)))
      elif [ -r "$d/charge_now" ]; then
        now=$((now + $(cat "$d/charge_now"))); full=$((full + $(cat "$d/charge_full" 2>/dev/null || echo 0)))
        rate=$((rate + $(cat "$d/current_now" 2>/dev/null || echo 0)))
      fi
    elif [ "$(cat "$d/online" 2>/dev/null || echo 0)" = "1" ]; then
      CHARGER=1
    fi
  done
  [ "$n" -gt 0 ] || return 1
  if [ "$full" -gt 0 ]; then PCT=$(( (now * 100 + full / 2) / full )); else PCT=$((cap_sum / n)); fi
  [ "$PCT" -gt 100 ] && PCT=100
  [ "$rate" -gt 0 ] && [ "$CHARGER" = 0 ] && MINS=$(( now * 60 / rate ))
  return 0
}

left_text() {
  [ -n "${MINS:-}" ] || { echo ""; return; }
  if [ "$MINS" -ge 60 ]; then printf 'About %d h %02d min of flight time left. ' $((MINS / 60)) $((MINS % 60))
  else printf 'About %d min of flight time left. ' "$MINS"; fi
}

# ---------- theme-colored icons ----------
palette() {
  local t; t="$(cat "$RETRO_DIR/current" 2>/dev/null || echo orbit)"
  # shellcheck disable=SC1090
  [ -f "$RETRO_DIR/themes/$t.palette" ] && source "$RETRO_DIR/themes/$t.palette"
  : "${BAR_BG:=#F3E6C8}" "${BAR_OUTLINE:=#1B2230}" "${ACCENT:=#E8742C}" "${WARN:=#D9482B}" "${FG:=#F3E6C8}" "${BG2:=#22304A}"
}

gauge_icon() {  # gauge_icon <pct> <file>
  local pct="$1" out="$2" ang x y
  ang="$(awk -v p="$pct" 'BEGIN{print 180 - p * 1.8}')"     # 0% = left (E), 100% = right (F)
  x="$(awk -v a="$ang" 'BEGIN{printf "%.2f", 32 + 19*cos(a*3.14159265/180)}')"
  y="$(awk -v a="$ang" 'BEGIN{printf "%.2f", 40 - 19*sin(a*3.14159265/180)}')"
  cat > "$out" <<SVG
<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 64 64">
<rect x="3" y="7" width="58" height="50" rx="12" fill="$BAR_BG" stroke="$BAR_OUTLINE" stroke-width="3.2"/>
<path d="M10 40 A22 22 0 0 1 54 40" fill="none" stroke="$BAR_OUTLINE" stroke-width="7" stroke-linecap="round"/>
<path d="M10 40 A22 22 0 0 1 54 40" fill="none" stroke="$ACCENT" stroke-width="3.6" stroke-linecap="round"/>
<path d="M10 40 A22 22 0 0 1 14.2 27.1" fill="none" stroke="$WARN" stroke-width="3.6" stroke-linecap="round"/>
<text x="11" y="52" font-family="DejaVu Sans" font-weight="bold" font-size="9" fill="$BAR_OUTLINE">E</text>
<text x="47" y="52" font-family="DejaVu Sans" font-weight="bold" font-size="9" fill="$BAR_OUTLINE">F</text>
<path d="M32 40 L$x $y" stroke="$BAR_OUTLINE" stroke-width="3.4" stroke-linecap="round"/>
<path d="M32 40 L$x $y" stroke="$WARN" stroke-width="1.6" stroke-linecap="round"/>
<circle cx="32" cy="40" r="4" fill="$BAR_OUTLINE"/>
</svg>
SVG
}

dock_icon() {  # dock_icon <file>
  cat > "$1" <<SVG
<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 64 64">
<circle cx="32" cy="32" r="27" fill="$BAR_BG" stroke="$BAR_OUTLINE" stroke-width="3.2"/>
<circle cx="32" cy="32" r="20" fill="$ACCENT"/>
<path d="M27 19 v8 M37 19 v8" stroke="$BAR_OUTLINE" stroke-width="3.4" stroke-linecap="round"/>
<path d="M22 27 h20 v5 a10 10 0 0 1 -20 0 Z" fill="$BAR_BG" stroke="$BAR_OUTLINE" stroke-width="2.8" stroke-linejoin="round"/>
<path d="M32 42 v6" stroke="$BAR_OUTLINE" stroke-width="3.4" stroke-linecap="round"/>
<path d="M33.5 29.5 l-3.5 5 h4 l-3.5 5" fill="none" stroke="$BAR_OUTLINE" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/>
</svg>
SVG
}

# ---------- output ----------
LOG="$RUN/retro-orbit-fuel.log"

play() {  # play <name> — fuel sounds always play (Do Not Disturb doesn't silence them)
  local f="$SND/$1.ogg"
  [ -f "$f" ] || { echo "$(date +%T) missing sound $f" >> "$LOG"; return 0; }
  if command -v pw-play >/dev/null 2>&1; then setsid -f pw-play "$f" >/dev/null 2>>"$LOG"
  elif command -v paplay >/dev/null 2>&1; then setsid -f paplay "$f" >/dev/null 2>>"$LOG"
  elif command -v mpv >/dev/null 2>&1; then setsid -f mpv --no-video --really-quiet "$f" >/dev/null 2>>"$LOG"
  else echo "$(date +%T) no audio player (pw-play / paplay / mpv) found" >> "$LOG"; fi
}

notify() {  # notify <timeout ms, 0 = stay> <icon> <summary> <body>
  # Sent as "critical" so it pops up on screen even in Do Not Disturb; the ones that should
  # go away on their own are closed after their timeout (critical ones otherwise stay).
  command -v notify-send >/dev/null 2>&1 || { echo "$(date +%T) notify-send not found" >> "$LOG"; return 0; }
  local ms="$1"
  NOTE_ID="$(notify-send -p -a "Retro Orbit" -u critical -t "$ms" -i "$2" "$3" "$4" 2>>"$LOG")" || true
  if [ "$ms" -gt 0 ] && [[ "${NOTE_ID:-}" =~ ^[0-9]+$ ]]; then
    ( sleep "$(( (ms + 999) / 1000 ))"; close_note "$NOTE_ID" ) &
  fi
}

close_note() {  # close_note <id>
  [[ "${1:-}" =~ ^[0-9]+$ ]] && command -v gdbus >/dev/null 2>&1 || return 0
  gdbus call --session --dest org.freedesktop.Notifications --object-path /org/freedesktop/Notifications \
    --method org.freedesktop.Notifications.CloseNotification "$1" >/dev/null 2>&1 || true
}

alert_half() {
  palette; local ic="$RUN/retro-orbit-fuel-half.svg"; gauge_icon "$PCT" "$ic"
  notify 6000 "$ic" "Fuel at half — ${PCT}%" "$(left_text)"
  play fuel-half
}
alert_low() {
  palette; local ic="$RUN/retro-orbit-fuel-low.svg"; gauge_icon "$PCT" "$ic"
  notify 8000 "$ic" "Fuel low — ${PCT}%" "$(left_text)Plug in to refuel."
  play fuel-low
}
alert_crit() {
  palette; local ic="$RUN/retro-orbit-fuel-crit.svg"; gauge_icon "$PCT" "$ic"
  notify 0 "$ic" "Fuel critical — ${PCT}%" "$(left_text)Dock with a charger now."
  echo "${NOTE_ID:-}" > "$RUN/retro-orbit-fuel-critical.id"
  play fuel-critical
}
alert_dock() {
  palette; local ic="$RUN/retro-orbit-dock.svg"; dock_icon "$ic"
  close_note "$(cat "$RUN/retro-orbit-fuel-critical.id" 2>/dev/null)"; rm -f "$RUN/retro-orbit-fuel-critical.id"
  notify 3500 "$ic" "Docked" "Refueling — ${PCT}%"
  play dock
}

# ---------- commands ----------
case "${1:-status}" in
  daemon)
    exec 7>"$RUN/retro-orbit-fuel.lock"
    flock -n 7 || exit 0                       # already running
    read_power || exit 0                       # no battery (desktop) — nothing to watch
    last_charger="$CHARGER"; warned=0          # 0 none, 1 half sent, 2 low sent, 3 critical sent
    while :; do
      if [ ! -f "$OFF" ] && read_power; then
        if [ "$CHARGER" = 1 ]; then
          [ "$last_charger" = 0 ] && alert_dock
          warned=0
        else
          if [ "$PCT" -le "$CRIT" ] && [ "$warned" -lt 3 ]; then alert_crit; warned=3
          elif [ "$PCT" -le "$LOW" ] && [ "$warned" -lt 2 ]; then alert_low; warned=2
          elif [ "$PCT" -le "$HALF" ] && [ "$warned" -lt 1 ]; then alert_half; warned=1
          fi
        fi
        last_charger="$CHARGER"
      fi
      sleep 3
    done ;;
  test)
    read_power || { PCT=50; MINS=""; }
    real="$PCT"
    PCT=50; MINS=150; alert_half; sleep 3
    PCT=20; MINS=70; alert_low; sleep 3
    PCT=10; MINS=25; alert_crit; sleep 3
    PCT="$real"; alert_dock
    echo "Played: fuel at half, fuel low, fuel critical, docked" ;;
  off) touch "$OFF"; echo "Fuel alerts off (back on with: retro-theme --fuel on)" ;;
  on)  rm -f "$OFF"; echo "Fuel alerts on" ;;
  status)
    if read_power; then echo "battery: ${PCT}%  charger: $([ "$CHARGER" = 1 ] && echo yes || echo no)  alerts: $([ -f "$OFF" ] && echo off || echo on)"
    else echo "No battery found"; fi
    pgrep -f 'fuel-alerts.sh daemon' >/dev/null && echo "watcher: running" || echo "watcher: NOT running (start: setsid -f ~/.config/retro-orbit/fuel-alerts.sh daemon)"
    if [ -s "$LOG" ]; then echo "recent problems:"; tail -n 5 "$LOG"; fi
    exit 0 ;;
  *) sed -n '3,12p' "$0"; exit 1 ;;
esac
