#!/usr/bin/env bash
# Retro Orbit — web apps: a site in its own browser window, with a launcher entry (SUPER+D).
#   webapp.sh install "<name>" <url> [icon]  → add one (icon: icon-theme name; empty: the site's own icon)
#   webapp.sh remove "<name>"                → remove one
#   webapp.sh list                           → installed web apps
#   webapp.sh pick install|remove            → choose from a menu (menu → Install / Remove → Web app)
set -uo pipefail

RD="${RETRO_DIR:-${XDG_CONFIG_HOME:-$HOME/.config}/retro-orbit}"
APPS="${XDG_DATA_HOME:-$HOME/.local/share}/applications"
ICONS="${XDG_DATA_HOME:-$HOME/.local/share}/icons/retro-webapps"
note() { echo "$1"; command -v notify-send >/dev/null 2>&1 && [ -n "${WAYLAND_DISPLAY:-}" ] && notify-send -a "Retro Orbit" "$1"; return 0; }
slug() { echo "$1" | tr 'A-Z' 'a-z' | tr -cs 'a-z0-9' '-' | sed 's/^-//; s/-$//'; }
file_of() { echo "$APPS/retro-webapp-$(slug "$1").desktop"; }

browser() {  # a Chromium-based browser opens a site as an app window; Firefox gets a plain window
  local b
  for b in chromium google-chrome-stable brave microsoft-edge-stable vivaldi-stable; do
    command -v "$b" >/dev/null 2>&1 && { echo "$b --app=%U"; return; }
  done
  command -v firefox >/dev/null 2>&1 && { echo "firefox --new-window %U"; return; }
  return 1
}

install_app() {
  local name="$1" url="$2" icon="${3:-}" exec s
  [[ "$url" =~ ^https?:// ]] || { note "Not a web address: $url"; return 1; }
  exec="$(browser)" || { note "Install a browser first (Chromium, Chrome, Brave or Firefox)"; return 1; }
  s="$(slug "$name")"
  if [ -z "$icon" ]; then   # the site's own icon, when it has one at /favicon.ico (self-signed homelab certs allowed)
    mkdir -p "$ICONS"
    if curl -fsSLk --max-time 8 "${url%/}/favicon.ico" -o "$ICONS/$s.ico" 2>/dev/null \
       && magick "$ICONS/$s.ico[0]" -resize 128x128 "$ICONS/$s.png" 2>/dev/null; then icon="$ICONS/$s.png"
    else icon=web-browser; fi
    rm -f "$ICONS/$s.ico"
  fi
  mkdir -p "$APPS"
  cat > "$(file_of "$name")" <<EOF
[Desktop Entry]
Type=Application
Name=$name
Comment=Web app: $url
Exec=${exec//%U/$url}
Icon=$icon
Categories=Network;WebBrowser;
X-Retro-Orbit-Webapp=$url
EOF
  update-desktop-database "$APPS" >/dev/null 2>&1
  note "Web app added: $name (SUPER+D)"
}

remove_app() {
  local f; f="$(file_of "$1")"
  [ -f "$f" ] || { note "No web app called $1"; return 1; }
  rm -f "$f" "$ICONS/$(slug "$1").png"
  note "Web app removed: $1"
}

list() { local f n=0
  for f in "$APPS"/retro-webapp-*.desktop; do
    grep -q '^X-Retro-Orbit-Webapp=' "$f" 2>/dev/null || continue; n=$((n+1))
    printf '%-20s %s\n' "$(sed -n 's/^Name=//p' "$f")" "$(sed -n 's/^X-Retro-Orbit-Webapp=//p' "$f")"
  done
  [ "$n" -gt 0 ] || echo "No web apps yet (retro-orbit app web)."; }

pick() {
  local cfg="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/rofi/config.rasi" opts="" name url icon choice
  [ -f "$cfg" ] || cfg=""
  r() { rofi -dmenu -i ${cfg:+-config "$cfg"} "$@"; }
  if [ "${1:-install}" = remove ]; then
    choice="$(list | sed 's/  .*//' | sed 's/ *$//' | r -p "Remove web app")" || return 0
    [ -n "$choice" ] && remove_app "$choice"; return
  fi
  while IFS='|' read -r name url icon; do
    name="$(echo $name)"; url="$(echo $url)"
    case "$name" in ''|'#'*) continue ;; esac
    [ -f "$(file_of "$name")" ] || opts+="$name"$'\n'
  done < "$RD/webapps.list"
  opts+="Another site…"
  choice="$(printf '%s\n' "$opts" | r -p "Add web app")" || return 0
  if [ "$choice" = "Another site…" ]; then
    name="$(r -p "Name" < /dev/null)" || return 0
    url="$(r -p "Address (https://…)" < /dev/null)" || return 0
    [ -n "$name" ] && [ -n "$url" ] && install_app "$name" "$url"
  elif [ -n "$choice" ]; then
    IFS='|' read -r name url icon < <(grep -E "^$choice[[:space:]]*\|" "$RD/webapps.list" | head -n1)
    install_app "$(echo $name)" "$(echo $url)" "$(echo $icon)"
  fi
}

case "${1:-}" in
  install) [ -n "${3:-}" ] || { sed -n '3p' "$0" | sed 's/^# *//'; exit 1; }; install_app "$2" "$3" "${4:-}" ;;
  remove)  [ -n "${2:-}" ] || exit 1; remove_app "$2" ;;
  list)    list ;;
  pick)    pick "${2:-install}" ;;
  *) sed -n '3,6p' "$0" | sed 's/^# *//'; exit 1 ;;
esac
