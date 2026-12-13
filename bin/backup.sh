#!/usr/bin/env bash
# Retro Orbit — back up, restore and uninstall (retro-orbit backup | restore | uninstall)
#   backup.sh backup [file]    → your choices in one archive (theme, design, font, bar layout, toggles, widget
#                                 cards and spots, location, calendar link, picked wallpapers, custom theme,
#                                 user.lua / monitors.lua, web apps); default ~/retro-orbit-backup-<date>.tar.gz
#   backup.sh restore <file>   → put those choices back on this PC (any Retro Orbit install) and apply them
#   backup.sh uninstall        → remove Retro Orbit: boot, login and app themes back to how they were, your
#                                 configs from before the first install back; packages stay (asks first)
set -uo pipefail

CFG="${XDG_CONFIG_HOME:-$HOME/.config}"
RD="$CFG/retro-orbit"
HYPR="$CFG/hypr"
RT="$RD/retro-theme.sh"
say()  { printf '\033[38;2;232;116;44m::\033[0m %s\n' "$*"; }
warn() { printf '\033[38;2;200;69;44m!!\033[0m %s\n' "$*"; }
# state files kept in ~/.config/retro-orbit (everything else there is copied from the repo)
STATE_FILES="current design font clock boot-parts widgets-layout.json widgets-hidden proxmox.host calendar.url obsidian-vaults"
SKIP_FLAGS='^\.(pending-|update-|spotify-js-version|welcomed|gamemode)'

backup() {
  local out="${1:-$HOME/retro-orbit-backup-$(date +%Y%m%d-%H%M%S).tar.gz}" tmp f
  [ -d "$RD" ] || { warn "Retro Orbit isn't installed here."; exit 1; }
  tmp="$(mktemp -d)"; mkdir -p "$tmp/rd" "$tmp/weather" "$tmp/hypr" "$tmp/apps" "$tmp/icons"
  for f in $STATE_FILES; do [ -e "$RD/$f" ] && cp -a "$RD/$f" "$tmp/rd/"; done
  for f in "$RD"/.[a-z]*; do [ -f "$f" ] && ! basename "$f" | grep -qE "$SKIP_FLAGS" && cp -a "$f" "$tmp/rd/"; done
  cp -a "$RD"/wallpaper-*.png "$tmp/rd/" 2>/dev/null
  [ -d "$RD/custom" ] && cp -a "$RD/custom" "$tmp/rd/"
  basename "$(readlink "$HYPR/waybar/config" 2>/dev/null)" > "$tmp/rd/bar-layout" 2>/dev/null
  cp -a "$CFG/waybar-weather/." "$tmp/weather/" 2>/dev/null
  for f in user.lua monitors.lua; do [ -f "$HYPR/$f" ] && cp -a "$HYPR/$f" "$tmp/hypr/"; done
  cp -a "$HOME"/.local/share/applications/retro-webapp-*.desktop "$tmp/apps/" 2>/dev/null
  cp -a "$HOME"/.local/share/icons/retro-webapps/. "$tmp/icons/" 2>/dev/null
  cat "$RD/VERSION" > "$tmp/VERSION" 2>/dev/null
  ( umask 077; tar -czf "$out" -C "$tmp" . ) || { rm -rf "$tmp"; warn "Couldn't write $out"; exit 1; }
  rm -rf "$tmp"
  say "Backup: $out"
  [ -n "${WAYLAND_DISPLAY:-}" ] && notify-send -a "Retro Orbit" "Retro Orbit" "Backup saved: ${out/#$HOME/\~}" 2>/dev/null
  [ -f "$RD/calendar.url" ] && say "It holds your private calendar link, so it's readable by you only. Keep it private."
  return 0
}

restore() {
  local file="${1:-}" tmp t d l
  if [ -z "$file" ] && command -v rofi >/dev/null 2>&1; then   # no file: pick one of the backups in ~
    file="$(ls -t "$HOME"/retro-orbit-*.tar.gz 2>/dev/null | rofi -dmenu -i -p "Restore which backup" -l 8)" || exit 0
  fi
  [ -f "$file" ] || { warn "usage: retro-orbit restore <backup .tar.gz>"; exit 1; }
  [ -x "$RT" ] || { warn "Install Retro Orbit first, then restore."; exit 1; }
  tmp="$(mktemp -d)"
  tar -xzf "$file" -C "$tmp" --no-same-owner || { rm -rf "$tmp"; warn "That isn't a Retro Orbit backup."; exit 1; }
  [ -d "$tmp/rd" ] || { rm -rf "$tmp"; warn "That isn't a Retro Orbit backup."; exit 1; }
  d="$(cat "$tmp/rd/design" 2>/dev/null)"
  [ -n "$d" ] && [ "$d" != "$(cat "$RD/design" 2>/dev/null)" ] && "$RT" --design "$d" >/dev/null 2>&1
  cp -a "$tmp/rd/." "$RD/"; rm -f "$RD/bar-layout"
  [ -d "$RD/custom" ] && cp -f "$RD/custom/custom.palette" "$RD/themes/" 2>/dev/null && cp -f "$RD/custom/wallpaper.png" "$RD/wallpapers/custom.png" 2>/dev/null
  mkdir -p "$CFG/waybar-weather" "$HYPR" "$HOME/.local/share/applications" "$HOME/.local/share/icons/retro-webapps"
  cp -a "$tmp/weather/." "$CFG/waybar-weather/" 2>/dev/null
  cp -a "$tmp/hypr/." "$HYPR/" 2>/dev/null
  cp -a "$tmp/apps/." "$HOME/.local/share/applications/" 2>/dev/null
  cp -a "$tmp/icons/." "$HOME/.local/share/icons/retro-webapps/" 2>/dev/null
  t="$(cat "$RD/current" 2>/dev/null || echo orbit)"; [ -f "$RD/themes/$t.palette" ] || t=orbit
  "$RT" --render >/dev/null 2>&1; "$RT" "$t" >/dev/null 2>&1
  l="$(cat "$tmp/rd/bar-layout" 2>/dev/null)"
  [ -n "$l" ] && [ -f "$HYPR/waybar/configs/$l" ] && ln -sf "$HYPR/waybar/configs/$l" "$HYPR/waybar/config"
  if [ -n "${WAYLAND_DISPLAY:-}" ]; then
    hyprctl reload >/dev/null 2>&1
    "$RD/bin/refresh.sh" >/dev/null 2>&1
    if [ -f "$RD/.widgets-on" ]; then "$RT" --widgets on >/dev/null 2>&1; else "$RT" --widgets off >/dev/null 2>&1; fi
    "$RD/live-wallpaper.sh" sync >/dev/null 2>&1
  fi
  rm -rf "$tmp"
  say "Restored from $file (theme: $t)."
}

uninstall() {
  [ -d "$RD" ] || { warn "Retro Orbit isn't installed here."; exit 1; }
  if [ ! -t 0 ] && [ -z "${RETRO_YES:-}" ]; then   # from the menu: ask in a terminal
    exec kitty --title "Retro Orbit uninstall" -e bash -c '"$0" uninstall; echo; read -rp "Press Enter to close." _' "$0"
  fi
  local ans first ts; ts="$(date +%Y%m%d-%H%M%S)"
  echo "This removes Retro Orbit from your account:"
  echo "  - boot screens, login screen, app and browser themes go back to how they were (asks for your password)"
  echo "  - your configs from before the first install come back (hypr, kitty, swaync, ...)"
  echo "  - ~/.config/retro-orbit is moved to ~/.config/retro-orbit-removed-$ts (not deleted)"
  echo "  - installed packages and system snapshots stay"
  if [ -z "${RETRO_YES:-}" ]; then read -rp "Uninstall Retro Orbit? [y/N] " ans; [[ "$ans" =~ ^[Yy] ]] || { echo "Nothing changed."; exit 0; }; fi
  backup "$HOME/retro-orbit-before-uninstall-$ts.tar.gz" || true

  say "Stopping the widgets, animated wallpaper and helpers"
  "$RD/bin/gamemode.sh" off >/dev/null 2>&1 || true
  pkill -f 'retro-orbit/widgets/run.sh'; pkill -f 'qs -p .*retro-orbit/'; pkill -f 'retro-orbit/bin/app-mods.sh'
  pkill -f 'retro-orbit/fuel-alerts.sh'; pkill -f 'retro-orbit/bar-autohide.sh'
  "$RD/live-wallpaper.sh" off >/dev/null 2>&1 || true

  say "Putting app themes back"
  [ -f "$RD/.spotify-enabled" ] && "$RT" --restore-spotify >/dev/null 2>&1
  [ -d "$CFG/vesktop" ] || [ -d "$CFG/Vencord" ] && "$RT" --restore-discord >/dev/null 2>&1
  [ -f "$RD/.steam-enabled" ] && "$RT" --restore-steam >/dev/null 2>&1
  "$RT" --obsidian off >/dev/null 2>&1
  [ -f "$RD/.apps-enabled" ] && "$RT" --restore-apps >/dev/null 2>&1
  "$RT" --restore-lock >/dev/null 2>&1

  say "System parts (asks for your password)"
  [ -f "$RD/.boot-enabled" ] && { "$RT" --restore-boot || warn "Boot screens not restored: run retro-theme --restore-boot"; }
  [ -f "$RD/.login-enabled" ] && { "$RT" --restore-login || warn "Login screen not restored: run retro-theme --restore-login"; }
  sudo rm -f /etc/chromium/policies/managed/retro-orbit.json /etc/brave/policies/managed/retro-orbit.json /etc/opt/chrome/policies/managed/retro-orbit.json
  if [ -f /etc/systemd/system/retro-orbit-boot.path ]; then
    sudo systemctl disable --now retro-orbit-boot.path retro-orbit-boot.service >/dev/null 2>&1
    sudo rm -f /etc/systemd/system/retro-orbit-boot.path /etc/systemd/system/retro-orbit-boot.service
    sudo rm -rf /usr/local/share/retro-orbit /var/lib/retro-orbit; sudo systemctl daemon-reload
  fi
  sudo rm -f /etc/sddm.conf.d/10-retro-orbit.conf

  # configs from before the first install (install.sh keeps them in ~/.config/retro-orbit-backup-<time>)
  first="$(ls -d "$CFG"/retro-orbit-backup-* 2>/dev/null | sort | head -n1)"
  if [ -n "$first" ] && [ -d "$first/.config/hypr" ]; then
    mv "$HYPR" "$CFG/hypr-retro-orbit-$ts" && cp -a "$first/.config/hypr" "$HYPR" && say "Your previous Hyprland config is back."
  else
    warn "No Hyprland config from before Retro Orbit was found, so ~/.config/hypr stays (it has no Retro Orbit scripts after this)."
  fi
  if [ -n "$first" ]; then
    local f; for f in .config/kitty/kitty.conf .config/swaync/config.json .zshrc .bashrc; do
      [ -e "$first/$f" ] && cp -a "$first/$f" "$HOME/$f" && say "Restored ~/$f"
    done
  fi
  # the PATH and prompt lines install.sh added (a comment line "# retro-orbit: ..." plus the line after it)
  for f in "$HOME/.zshrc" "$HOME/.bashrc"; do
    [ -f "$f" ] && python3 - "$f" <<'PY'
import sys
p = sys.argv[1]; out = []; lines = open(p).read().split("\n"); skip = False
for l in lines:
    if skip: skip = False; continue
    if l.startswith("# retro-orbit:"): skip = True; continue
    if "# retro-orbit: pokefetch" in l: continue
    out.append(l)
open(p, "w").write("\n".join(out))
PY
  done
  rm -f "$HOME/.local/bin/retro-theme" "$HOME/.local/bin/retro-orbit"
  rm -f "$HOME"/.local/share/applications/retro-webapp-*.desktop
  mv "$RD" "$CFG/retro-orbit-removed-$ts"
  say "Retro Orbit is removed. Log out and back in to finish."
  say "Your choices were saved first: ~/retro-orbit-before-uninstall-$ts.tar.gz"
  say "Undo: move ~/.config/retro-orbit-removed-$ts back to ~/.config/retro-orbit, or reinstall and run: retro-orbit restore <that file>"
}

case "${1:-}" in
  backup) backup "${2:-}" ;;
  restore) restore "${2:-}" ;;
  uninstall) uninstall ;;
  *) sed -n '3,8p' "$0" | sed 's/^# *//'; exit 1 ;;
esac
