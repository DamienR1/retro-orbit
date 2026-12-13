#!/usr/bin/env bash
# Retro Orbit — update everything (retro-orbit update, menu → Update):
# a system snapshot, Retro Orbit itself, its pending migrations, then every system package.
#   update.sh           → run the update (asks for your password)
#   update.sh check     → exit 0 and print the new version when GitHub has a newer Retro Orbit
#   update.sh migrate   → only run pending migrations
#   update.sh status    → bar icon (JSON) when a newer Retro Orbit is out; checks GitHub at most every 6 hours
set -uo pipefail

RD="${RETRO_DIR:-${XDG_CONFIG_HOME:-$HOME/.config}/retro-orbit}"
SRC="${RETRO_SRC:-$HOME/.local/share/retro-orbit}"
DONE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/retro-orbit/migrations"

say()  { printf '\033[38;2;232;116;44m::\033[0m %s\n' "$*"; }
warn() { printf '\033[38;2;200;69;44m!!\033[0m %s\n' "$*"; }
newer() { [ "$1" != "$2" ] && [ "$(printf '%s\n%s\n' "$1" "$2" | sort -V | tail -1)" = "$2" ]; }  # newer <mine> <theirs>

check() {
  [ -d "$SRC/.git" ] || return 1
  timeout 30 git -C "$SRC" fetch -q origin 2>/dev/null || return 1
  local mine theirs
  mine="$(cat "$RD/VERSION" 2>/dev/null || echo 0)"
  theirs="$(git -C "$SRC" show FETCH_HEAD:VERSION 2>/dev/null)" || return 1
  newer "$mine" "$theirs" && echo "$theirs"
}

migrate() {  # each migrations/<unix time>.sh runs once, in order; a failure stops here and retries next time
  mkdir -p "$DONE_DIR"
  local f n
  for f in "$SRC"/migrations/*.sh; do
    [ -e "$f" ] || continue
    n="$(basename "$f")"
    [ -e "$DONE_DIR/$n" ] && continue
    say "Migration $n: $(sed -n '2s/^# *//p' "$f")"
    if RETRO_DIR="$RD" bash "$f"; then touch "$DONE_DIR/$n"
    else warn "Migration $n failed; it runs again on the next update"; return 1; fi
  done
}

status() {  # the bar's update icon: reads a cached check, refreshes it in the background when stale
  local cache="$RD/.update-available" stamp="$RD/.update-checked" v
  if [ ! -e "$stamp" ] || [ -n "$(find "$stamp" -mmin +360 2>/dev/null)" ]; then
    touch "$stamp"
    setsid -f bash -c '"$0" check > "$1.tmp"; mv -f "$1.tmp" "$1"; pkill -RTMIN+10 waybar' "$0" "$cache" >/dev/null 2>&1
  fi
  v="$(cat "$cache" 2>/dev/null)"
  if [ -n "$v" ] && newer "$(cat "$RD/VERSION" 2>/dev/null || echo 0)" "$v"; then
    printf '{"text":"󰚰","class":"available","tooltip":"Retro Orbit %s is out: click to update"}\n' "$v"
  else echo '{"text":""}'; fi
}

case "${1:-}" in
  check)   # quiet for the bar (status); a person in a terminal gets an answer either way
           if check; then exit 0; fi
           [ -t 1 ] && echo "Retro Orbit $(cat "$RD/VERSION" 2>/dev/null) is up to date (or GitHub couldn't be reached)."
           exit 1 ;;
  status)  status; exit ;;
  migrate) migrate; exit ;;
  "") ;;
  *) sed -n '4,7p' "$0" | sed 's/^# *//'; exit 1 ;;
esac

# ---- 1. snapshot (only when snapper is set up: retro-theme --snapshots)
if command -v snapper >/dev/null 2>&1 && [ -f /etc/snapper/configs/root ]; then
  say "Taking a system snapshot (bootable from the GRUB menu if this update breaks something)"
  sudo snapper -c root create -c number -d "before retro-orbit update" || warn "No snapshot taken"
fi

# ---- 2. Retro Orbit itself
if [ -d "$SRC/.git" ]; then
  say "Updating Retro Orbit"
  if git -C "$SRC" pull --ff-only; then
    bash "$SRC/install.sh" "$(cat "$RD/current" 2>/dev/null || echo orbit)" || warn "install.sh failed"
    migrate
  else
    warn "Couldn't update $SRC (local changes?). Skipped Retro Orbit; packages still update."
  fi
else
  warn "No Retro Orbit copy in $SRC: run setup.sh once to get one"
fi

# ---- 3. system packages (snap-pac also snapshots around this when installed)
say "Updating system packages"
sudo pacman -Syu || warn "pacman update failed"
if command -v yay >/dev/null 2>&1; then
  say "Updating AUR packages"
  yay -Sua || warn "AUR update failed"
fi

rm -f "$RD/.update-available"; pkill -RTMIN+10 waybar 2>/dev/null   # the bar icon goes away
say "Update finished: Retro Orbit $(cat "$RD/VERSION" 2>/dev/null || echo '?')"
command -v notify-send >/dev/null 2>&1 && [ -n "${WAYLAND_DISPLAY:-}" ] && notify-send -a "Retro Orbit" "Update finished"
if [ -t 0 ]; then read -rsn1 -p "Press a key to close" _; echo; fi
