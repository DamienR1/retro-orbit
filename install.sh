#!/usr/bin/env bash
# Retro Orbit — theme pack installer for JaKooLit's Arch-Hyprland (Hyprland-Dots)
# Run from inside the retro-orbit folder:  ./install.sh [theme]
# Themes: orbit (default), expedition, red-planet
# Everything it changes is backed up to ~/.config/retro-orbit-backup-<timestamp>/

set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CFG="$HOME/.config"
RETRO_DIR="$CFG/retro-orbit"
BACKUP="$CFG/retro-orbit-backup-$(date +%Y%m%d-%H%M%S)"
THEME="${1:-orbit}"

say()  { printf '\033[38;2;232;116;44m::\033[0m %s\n' "$*"; }
warn() { printf '\033[38;2;200;69;44m!!\033[0m %s\n' "$*"; }

backup() {  # backup <path>  (keeps symlinks as symlinks)
  local p="$1"
  if [ -e "$p" ] || [ -L "$p" ]; then
    local rel="${p#$HOME/}"
    mkdir -p "$BACKUP/$(dirname "$rel")"
    cp -aP "$p" "$BACKUP/$rel"
  fi
}

if [ ! -d "$CFG/hypr" ]; then
  warn "~/.config/hypr not found. Install JaKooLit's Arch-Hyprland first, then run this."
  exit 1
fi

mkdir -p "$BACKUP"
say "Backups go to $BACKUP"

# ---------- Theme engine ----------
mkdir -p "$RETRO_DIR"
cp -r "$HERE/themes" "$HERE/templates" "$RETRO_DIR/"
mkdir -p "$RETRO_DIR/wallpapers"
cp "$HERE"/wallpapers/*.png "$RETRO_DIR/wallpapers/"
cp "$HERE/retro-theme.sh" "$RETRO_DIR/"
chmod +x "$RETRO_DIR/retro-theme.sh"
mkdir -p "$HOME/.local/bin"
ln -sf "$RETRO_DIR/retro-theme.sh" "$HOME/.local/bin/retro-theme"
say "Theme switcher installed to $RETRO_DIR (command: retro-theme)"

# Render once without reloading so the files exist before we hook them up
RETRO_NO_RELOAD=1 "$RETRO_DIR/retro-theme.sh" "$THEME" >/dev/null

# ---------- Waybar: select Retro Orbit layout + style ----------
if [ -d "$CFG/waybar" ]; then
  backup "$CFG/waybar/config"
  backup "$CFG/waybar/style.css"
  ln -sf "$CFG/waybar/configs/[TOP] Retro Orbit" "$CFG/waybar/config"
  ln -sf "$CFG/waybar/style/[Retro] Orbit.css"   "$CFG/waybar/style.css"
  say "Waybar: Retro Orbit selected"
fi

# ---------- Rofi ----------
if [ -f "$CFG/rofi/config.rasi" ] && ! grep -q 'RetroOrbit.rasi' "$CFG/rofi/config.rasi"; then
  backup "$CFG/rofi/config.rasi"
  sed -i 's|^\(\s*@theme\)|// \1|' "$CFG/rofi/config.rasi"
  printf '\n@theme "~/.config/rofi/themes/RetroOrbit.rasi"\n' >> "$CFG/rofi/config.rasi"
  say "Rofi: Retro Orbit selected"
fi

# ---------- Kitty ----------
if [ -f "$CFG/kitty/kitty.conf" ] && ! grep -q 'retro-orbit.conf' "$CFG/kitty/kitty.conf"; then
  backup "$CFG/kitty/kitty.conf"
  printf '\n# Retro Orbit (keep last so it wins over wallust)\ninclude retro-orbit.conf\n' >> "$CFG/kitty/kitty.conf"
  say "Kitty: Retro Orbit colors included"
fi

# ---------- Hyprland ----------
if ! grep -q 'RetroOrbit.conf' "$CFG/hypr/hyprland.conf"; then
  backup "$CFG/hypr/hyprland.conf"
  printf '\n# Retro Orbit (keep last so it wins over wallust)\nsource = $HOME/.config/hypr/UserConfigs/RetroOrbit.conf\n' >> "$CFG/hypr/hyprland.conf"
  say "Hyprland: borders + SUPER+CTRL+ALT+T theme picker added"
fi

# ---------- Fastfetch ----------
if [ -f "$HOME/.zshrc" ] && grep -q 'fastfetch -c' "$HOME/.zshrc" && ! grep -q 'retro-orbit.jsonc' "$HOME/.zshrc"; then
  backup "$HOME/.zshrc"
  sed -i 's|fastfetch -c [^ ]*|fastfetch -c $HOME/.config/fastfetch/retro-orbit.jsonc|' "$HOME/.zshrc"
  say "Fastfetch: new terminals will show the Retro Orbit preset"
fi

# ---------- Apply live ----------
"$RETRO_DIR/retro-theme.sh" "$THEME"

say "Done. Liftoff."
say "Switch themes: SUPER+CTRL+ALT+T, the ◐ button on the bar, or: retro-theme red-planet"
