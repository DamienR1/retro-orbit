#!/bin/bash
# Retro Orbit boot splash on Omarchy: the Retro Orbit Plymouth animation (pulsing star, loading
# squares, and the disk password prompt) in place of Omarchy's own splash.
#
#   omarchy/boot-splash.sh [new-age|retro]   install it in the current retro-* theme's colors
#   omarchy/boot-splash.sh restore           go back to Omarchy's splash
#
# Asks for your password (sudo). Omarchy 4.6 boots through its own Quickshell splash (the
# omarchy-splash initramfs hook); this swaps that hook for plymouth in a config file of our own,
# /etc/mkinitcpio.conf.d/99-retro-orbit-splash.conf, and rebuilds the boot image. The design
# defaults to the one your bar style goes with (btop, panels and omarchy: retro). Run it again
# after switching to another retro-* theme to recolor the splash.
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
repo=$here/..
conf=/etc/mkinitcpio.conf.d/99-retro-orbit-splash.conf
ply=/usr/share/plymouth/themes/retro-orbit

rebuild() {  # as omarchy-update-boot-splash does
  if [[ $(omarchy-boot-backend) == none ]]; then sudo mkinitcpio -P; else sudo omarchy-boot-rebuild; fi
}

if [[ ${1:-} == restore ]]; then
  sudo rm -f "$conf"
  sudo plymouth-set-default-theme omarchy
  rebuild
  echo "Omarchy's boot splash is back."
  exit 0
fi

design=${1:-}
if [[ -z $design ]]; then
  case $(cat "$HOME/.config/omarchy/orbit-bar-style" 2>/dev/null) in
    btop | panels | omarchy) design=retro ;;
    *) design=new-age ;;
  esac
fi
[[ $design == new-age || $design == retro ]] || { echo "Usage: boot-splash.sh [new-age|retro|restore]" >&2; exit 1; }

theme=$(cat "$HOME/.local/state/omarchy/current/theme.name" 2>/dev/null || true)
[[ $theme == retro-* ]] || theme=retro-orbit
file=$(. "$repo/themes/${theme#retro-}.palette" && echo "$FILE")
if [[ $design == retro ]]; then imgs=$repo/variants/retro/boot/plymouth/$file; else imgs=$repo/boot/plymouth/$file; fi
[[ -d $imgs ]] || { echo "No splash images in $imgs" >&2; exit 1; }

echo "Installing the Retro Orbit boot splash ($design, ${theme#retro-})..."
sudo mkdir -p "$ply"
sudo cp -f "$repo/boot/plymouth/retro-orbit.plymouth" "$repo/boot/plymouth/retro-orbit.script" "$ply/"
sudo cp -f "$imgs"/*.png "$ply/"
sudo plymouth-set-default-theme retro-orbit
# Omarchy's splash and plymouth can't both be in the image (its hook refuses to build then)
printf '%s\n' '# Retro Orbit boot splash (retro-orbit/omarchy/boot-splash.sh; "restore" removes this file)' \
  'HOOKS=("${HOOKS[@]/omarchy-splash/plymouth}")' | sudo tee "$conf" >/dev/null
rebuild
echo "Done: the Retro Orbit splash shows from the next boot. Undo: $0 restore"
