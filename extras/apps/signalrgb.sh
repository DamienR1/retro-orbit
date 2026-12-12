#!/usr/bin/env bash
# SignalRGB: adds SignalRGB's own pacman repo (pkgs.signalrgb.com) and its signing key, then installs it.
set -euo pipefail
FPR=9732D971D1DFC80AF59B30107A22FD695C82F229
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if ! grep -q '^\[signalrgb\]' /etc/pacman.conf /etc/pacman.d/*.conf 2>/dev/null; then
  sudo pacman-key --add "$HERE/signalrgb.asc"
  sudo pacman-key --lsign-key "$FPR"
  printf '[signalrgb]\nSigLevel = Required DatabaseOptional\nServer = https://pkgs.signalrgb.com/arch/stable/$arch\n' \
    | sudo tee /etc/pacman.d/signalrgb.conf >/dev/null
  echo 'Include = /etc/pacman.d/signalrgb.conf' | sudo tee -a /etc/pacman.conf >/dev/null
  sudo pacman -Sy
fi
sudo pacman -S --needed --noconfirm signalrgb
