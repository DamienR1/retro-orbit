#!/usr/bin/env bash
# Retro Orbit — one-command installer
#
#   curl -fsSL https://raw.githubusercontent.com/DamienR1/retro-orbit/main/setup.sh | bash
#   curl -fsSL https://raw.githubusercontent.com/DamienR1/retro-orbit/main/setup.sh | bash -s -- red-planet
#
# Made for KoolDots (LinuxBeginnings/Hyprland-Dots, Lua config).
#
# Running it again updates to the latest version and re-applies your current theme.

set -euo pipefail

REPO="${RETRO_REPO:-https://github.com/DamienR1/retro-orbit.git}"
SRC="$HOME/.local/share/retro-orbit"
THEME="${1:-}"

say() { printf '\033[38;2;232;116;44m::\033[0m %s\n' "$*"; }

if ! command -v git >/dev/null 2>&1; then
  say "Installing git…"
  sudo pacman -S --needed --noconfirm git
fi

if [ -d "$SRC/.git" ]; then
  say "Updating Retro Orbit…"
  git -C "$SRC" pull --ff-only
else
  say "Downloading Retro Orbit…"
  mkdir -p "$(dirname "$SRC")"
  git clone --depth 1 "$REPO" "$SRC"
fi

# Keep the current theme on updates unless one was asked for
if [ -z "$THEME" ] && [ -f "$HOME/.config/retro-orbit/current" ]; then
  THEME="$(cat "$HOME/.config/retro-orbit/current")"
fi

cd "$SRC"
bash ./install.sh "${THEME:-orbit}"
