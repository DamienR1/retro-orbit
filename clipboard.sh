#!/usr/bin/env bash
# Retro Orbit clipboard history (SUPER+ALT+V): KoolDots' cliphist menu logic in the
# "Clipboard logbook" rofi theme. Enter copies an entry, Ctrl+Del deletes it,
# Alt+Del wipes the history. Falls back to KoolDots' menu if the theme is missing.
set -uo pipefail   # not -e: rofi exits non-zero on cancel/delete/wipe

theme="$HOME/.config/hypr/rofi/retro-clipboard.rasi"
[ -f "$theme" ] || exec "$HOME/.config/hypr/scripts/ClipManager.sh"

notify() { command -v notify-send >/dev/null 2>&1 && notify-send -a Clipboard "$*"; }
for dep in cliphist rofi wl-copy; do
  command -v "$dep" >/dev/null 2>&1 || { notify "Clipboard: '$dep' is not installed."; exit 1; }
done

pkill -f "$(basename "$theme")" 2>/dev/null || true

# cliphist shows stored images as: [[ binary data 729 KiB png 1729x976 ]] — keep their MIME type
entry_mime() {
  [[ "$1" =~ \[\[\ binary\ data\ .*\ ([A-Za-z0-9]+)\ [0-9]+x[0-9]+\ \]\] ]] || return 0
  case "${BASH_REMATCH[1],,}" in
    png) echo image/png ;; jpg|jpeg) echo image/jpeg ;; gif) echo image/gif ;;
    webp) echo image/webp ;; bmp) echo image/bmp ;; tiff) echo image/tiff ;; svg) echo image/svg+xml ;;
  esac
}

while true; do
  result=$(rofi -i -dmenu -no-custom -kb-custom-1 "Control-Delete" -kb-custom-2 "Alt-Delete" \
    -config "$HOME/.config/hypr/rofi/config.rasi" -theme "$theme" < <(cliphist list))
  case $? in
    0) [ -n "$result" ] || exit 0
       mime="$(entry_mime "$result")"
       printf '%s' "$result" | cliphist decode | wl-copy ${mime:+--type "$mime"} || notify "Clipboard: failed to restore entry."
       exit 0 ;;
    1) exit 0 ;;
    10) cliphist delete <<<"$result" ;;
    11) cliphist wipe; wl-copy --clear 2>/dev/null || true ;;
    *) notify "Clipboard: rofi exited unexpectedly."; exit 1 ;;
  esac
done
