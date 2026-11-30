#!/bin/sh
# Retro Orbit — notification beep (run by swaync for each new notification).
# Quiet for Do Not Disturb, KoolDots' own low-urgency status pop-ups (volume, brightness, …)
# and screenshot notices (those have their own sound).
[ -f "${XDG_CONFIG_HOME:-$HOME/.config}/retro-orbit/.sounds-off" ] && exit 0   # sound effects turned off
[ "$(swaync-client -D 2>/dev/null)" = "true" ] && exit 0
case "$(printf '%s' "${SWAYNC_URGENCY:-normal}" | tr '[:upper:]' '[:lower:]')" in low) exit 0 ;; esac
case "$(printf '%s %s' "${SWAYNC_APP_NAME:-}" "${SWAYNC_SUMMARY:-}" | tr '[:upper:]' '[:lower:]')" in
  *volume*|*brightness*|*backlight*|*microphone*|*screenshot*|*"retro orbit"*) exit 0 ;;
esac
f="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/sounds/notification.ogg"
[ -f "$f" ] || exit 0
if command -v pw-play >/dev/null 2>&1; then exec pw-play "$f"; fi
if command -v paplay >/dev/null 2>&1; then exec paplay "$f"; fi
exit 0
