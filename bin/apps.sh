#!/usr/bin/env bash
# Retro Orbit — install or remove the optional apps and AI tools (apps.list, ai.list).
#   apps.sh install <key>…    → install them (setup.sh uses this for the installer's picks)
#   apps.sh remove <key>…     → remove their packages
#   apps.sh pick install|remove → choose from a menu, then run in a terminal (menu → Install / Remove)
#   apps.sh list              → key, installed or not, label
set -uo pipefail

RD="${RETRO_DIR:-${XDG_CONFIG_HOME:-$HOME/.config}/retro-orbit}"
SRC="${RETRO_SRC:-$HOME/.local/share/retro-orbit}"
say()  { printf '\033[38;2;232;116;44m::\033[0m %s\n' "$*"; }
warn() { printf '\033[38;2;200;69;44m!!\033[0m %s\n' "$*"; }

entries() {  # key|label|repo pkgs|AUR pkgs|services, trimmed, from both lists
  local f
  for f in "$SRC/apps.list" "$SRC/ai.list"; do
    [ -f "$f" ] || continue
    awk -F'|' '!/^[[:space:]]*(#|$)/ { for (i=1; i<=NF; i++) { gsub(/^[ \t]+|[ \t]+$/, "", $i); gsub(/[ \t]+/, " ", $i) }
      print $1 "|" $2 "|" $3 "|" $4 "|" $6 }' "$f"
  done
}

installed() {  # installed <repo pkgs> <aur pkgs>: every package present (script-only entries: never "installed")
  local p all="$1 $2"
  [ -n "${all// /}" ] || return 1
  for p in $all; do pacman -Q "$p" >/dev/null 2>&1 || return 1; done
}

install_keys() {
  local repo=() aur=() svc=() scripts=() steam=0 key label rp ap sv k found
  for k in "$@"; do
    found=0
    while IFS='|' read -r key label rp ap sv; do
      [ "$key" = "$k" ] || continue; found=1
      repo+=($rp); aur+=($ap); svc+=($sv)
      [ -z "$rp$ap" ] && [ -f "$SRC/extras/apps/$key.sh" ] && scripts+=("$SRC/extras/apps/$key.sh")
      [ "$key" = steam ] && steam=1
    done < <(entries)
    [ "$found" = 1 ] || warn "Unknown app: $k"
  done
  # setup.sh adds the extras' packages, so everything installs in one pacman and one AUR transaction
  repo+=(${RETRO_EXTRA_REPO:-}); aur+=(${RETRO_EXTRA_AUR:-})
  if [ "$steam" = 1 ] && ! grep -q '^\[multilib\]' /etc/pacman.conf; then
    say "Steam needs the multilib repo: turning it on in /etc/pacman.conf"
    sudo sed -i '/^#\[multilib\]/,/^#Include/ s/^#//' /etc/pacman.conf
    sudo pacman -Sy
  fi
  [ ${#repo[@]} -gt 0 ] && { sudo pacman -S --needed --noconfirm "${repo[@]}" || warn "Some apps didn't install: ${repo[*]}"; }
  if [ ${#aur[@]} -gt 0 ]; then
    local h=""; command -v yay >/dev/null 2>&1 && h=yay; [ -z "$h" ] && command -v paru >/dev/null 2>&1 && h=paru
    if [ -n "$h" ]; then "$h" -S --needed --noconfirm "${aur[@]}" || warn "Some AUR apps didn't install: ${aur[*]}"
    else warn "No AUR helper (yay/paru), so these AUR apps were skipped: ${aur[*]}"; fi
  fi
  local sc s
  for sc in "${scripts[@]}"; do bash "$sc" || warn "$(basename "$sc" .sh) didn't install; retry: bash $sc"; done
  for s in "${svc[@]}"; do sudo systemctl enable --now "$s" >/dev/null 2>&1 || warn "Couldn't start $s"; done
  if printf '%s\n' "${svc[@]}" | grep -qx docker.service; then
    sudo usermod -aG docker "$USER" && say "Docker: you're in the docker group after you log out and back in."
  fi
  return 0
}

remove_keys() {
  local pkgs=() key label rp ap sv k p
  for k in "$@"; do
    while IFS='|' read -r key label rp ap sv; do
      [ "$key" = "$k" ] || continue
      [ -z "$rp$ap" ] && warn "$label was installed by its own installer: remove it the way it describes"
      for p in $rp $ap; do pacman -Q "$p" >/dev/null 2>&1 && pkgs+=("$p"); done
    done < <(entries)
  done
  [ ${#pkgs[@]} -gt 0 ] || { say "Nothing to remove"; return 0; }
  sudo pacman -Rns "${pkgs[@]}"
}

pick() {  # pick install|remove: a rofi multi-select of what can be installed / removed
  local mode="$1" list="" key label rp ap sv cfg chosen
  while IFS='|' read -r key label rp ap sv; do
    if installed "$rp" "$ap"; then [ "$mode" = remove ] && list+="$label|$key"$'\n'
    else [ "$mode" = install ] && list+="$label|$key"$'\n'; fi
  done < <(entries)
  [ -n "$list" ] || { notify-send -a "Retro Orbit" "Nothing to $mode"; return 0; }
  cfg="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/rofi/config.rasi"; [ -f "$cfg" ] || cfg=""
  chosen="$(printf '%s' "$list" | cut -d'|' -f1 | rofi -dmenu -i -multi-select -p "${mode^} (shift+enter: several)" ${cfg:+-config "$cfg"})" || return 0
  local keys=() line
  while IFS= read -r line; do
    [ -n "$line" ] && keys+=("$(printf '%s' "$list" | grep -F "$line|" | head -n1 | cut -d'|' -f2)")
  done <<< "$chosen"
  [ ${#keys[@]} -gt 0 ] || return 0
  setsid -f kitty --class retro-orbit-term --title "Retro Orbit: $mode" bash -c \
    "'$0' $mode ${keys[*]}; echo; read -rsn1 -p 'Press a key to close'" >/dev/null 2>&1
}

case "${1:-}" in
  install) shift; install_keys "$@" ;;
  remove)  shift; remove_keys "$@" ;;
  pick)    pick "${2:-install}" ;;
  list)    while IFS='|' read -r key label rp ap sv; do
             printf '%-10s %-3s %s\n' "$key" "$(installed "$rp" "$ap" && echo yes || echo no)" "$label"
           done < <(entries) ;;
  *) sed -n '3,6p' "$0" | sed 's/^# *//'; exit 1 ;;
esac
