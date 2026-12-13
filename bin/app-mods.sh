#!/usr/bin/env bash
# Retro Orbit — theme Spotify (Spicetify), Discord (Vencord) and Steam (Millennium) by themselves.
# Each app has to be opened once before it can be themed, so setup only records the wish;
# this watcher (started at login) themes each app the first time it's closed after that first run.
#   app-mods.sh want spotify|discord|steam|obsidian   → theme it as soon as possible
#   app-mods.sh watch                        → wait for the apps (session start; exits when nothing is left)
#   app-mods.sh status                       → what's still waiting
set -uo pipefail

RD="${RETRO_DIR:-${XDG_CONFIG_HOME:-$HOME/.config}/retro-orbit}"
RT="$RD/retro-theme.sh"
CFG="${XDG_CONFIG_HOME:-$HOME/.config}"
export PATH="$HOME/.spicetify:$PATH"   # where the official Spicetify installer puts it
LOG="$RD/app-mods.log"
want() { [ -f "$RD/.pending-$1" ]; }
note() { notify-send -a "Retro Orbit" "$@" 2>/dev/null; return 0; }
done_() { rm -f "$RD/.pending-$1"; note "$2"; }

try_spotify() {  # Spotify writes its prefs on the first run; Spicetify patches it while it's closed
  [ -f "$CFG/spotify/prefs" ] && ! pgrep -x spotify >/dev/null || return 1
  "$RT" --spotify >>"$LOG" 2>&1 9>&- && done_ spotify "Spotify is themed" "Open it again to see Retro Orbit; it follows your theme switches."
}

try_discord() {  # Vencord patches ~/.config/discord, which Discord creates on its first run
  ls -d "$CFG"/discord/[0-9]* >/dev/null 2>&1 && ! pgrep -xi 'discord|Discord' >/dev/null || return 1
  local v; v="$(mktemp)"
  curl -fsSL https://vencord.dev/install.sh -o "$v" && printf 'n\n' | sh "$v" -install -branch auto >>"$LOG" 2>&1 || { rm -f "$v"; return 1; }
  rm -f "$v"
  mkdir -p "$CFG/Vencord/settings"   # Vencord's settings folder, so the theme is switched on before its first start
  "$RT" --discord >>"$LOG" 2>&1 9>&- && done_ discord "Discord is themed" "Open it again to see Retro Orbit (Vencord installed)."
}

try_steam() {  # Steam unpacks its UI (steamui) on the first run; Millennium loads the skin
  [ -n "$(ls -d "$HOME"/.local/share/Steam/steamui "$HOME"/.steam/steam/steamui 2>/dev/null)" ] \
    && ! pgrep -x 'steam|steamwebhelper' >/dev/null || return 1
  "$RT" --steam >>"$LOG" 2>&1 9>&- && done_ steam "Steam is themed" "Open it again to see Retro Orbit."
}

try_obsidian() {  # vaults Obsidian knows about (its first start makes or opens one)
  grep -q '"path"' "$CFG/obsidian/obsidian.json" 2>/dev/null || return 1
  "$RT" --obsidian all >>"$LOG" 2>&1 9>&- && done_ obsidian "Obsidian is themed" "Every vault now follows your Retro Orbit theme."
}

case "${1:-}" in
  want)
    case "${2:-}" in spotify|discord|steam|obsidian) touch "$RD/.pending-$2" ;; *) echo "want spotify|discord|steam|obsidian"; exit 1 ;; esac
    # already in a desktop session: start watching now, not at the next login (the lock keeps it to one)
    [ -n "${WAYLAND_DISPLAY:-}" ] && setsid -f "$0" watch >/dev/null 2>&1 </dev/null
    exit 0 ;;
  status)
    for a in spotify discord steam obsidian; do want "$a" && echo "$a: waiting for its first run"; done; exit 0 ;;
  watch)
    exec 9>"${XDG_RUNTIME_DIR:-/tmp}/retro-orbit-app-mods.lock"; flock -n 9 || exit 0   # one watcher per session
    ls "$RD"/.pending-* >/dev/null 2>&1 || exit 0
    apps=""; for a in spotify discord steam obsidian; do want "$a" && apps+="${a^}, "; done
    note "Themes waiting" "Open ${apps%, } once and close it: Retro Orbit themes it then."
    while ls "$RD"/.pending-* >/dev/null 2>&1; do
      for a in spotify discord steam obsidian; do want "$a" && "try_$a"; done
      sleep 20
    done ;;
  *) sed -n '5,7p' "$0" | sed 's/^# *//'; exit 1 ;;
esac
