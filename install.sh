#!/usr/bin/env bash
# Retro Orbit — installer: its own Hyprland config (Lua) plus the theme engine. No KoolDots needed.
#   ./install.sh [orbit|expedition|red-planet|…]
# Packages come from setup.sh. Files this replaces are backed up to ~/.config/retro-orbit-backup-<timestamp>/

set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CFG="${XDG_CONFIG_HOME:-$HOME/.config}"
HYPR="$CFG/hypr"
RETRO_DIR="$CFG/retro-orbit"
BACKUP="$CFG/retro-orbit-backup-$(date +%Y%m%d-%H%M%S)"
THEME="${1:-orbit}"

say()  { printf '\033[38;2;232;116;44m::\033[0m %s\n' "$*"; }
warn() { printf '\033[38;2;200;69;44m!!\033[0m %s\n' "$*"; }

backup() {  # copy a file or folder into the backup (keeps its path under $HOME)
  local p="$1"
  if [ -e "$p" ] || [ -L "$p" ]; then
    local rel="${p#$HOME/}"
    mkdir -p "$BACKUP/$(dirname "$rel")"
    cp -aP "$p" "$BACKUP/$rel"
  fi
}
ours() { [ -f "$1" ] && grep -q 'Retro Orbit' "$1"; }   # a config file Retro Orbit wrote

command -v Hyprland >/dev/null 2>&1 || command -v hyprland >/dev/null 2>&1 || {
  warn "Hyprland isn't installed. Run the full setup instead — it installs the packages first:"
  warn "  curl -fsSL https://raw.githubusercontent.com/DamienR1/retro-orbit/main/setup.sh | bash"
  exit 1
}

mkdir -p "$BACKUP" "$RETRO_DIR"
say "Backups go to $BACKUP"

# ------------------------------------------------------------------
# Hyprland config: a config that isn't ours (KoolDots or any other) is backed up, then replaced
# ------------------------------------------------------------------
FRESH=0; [ -f "$RETRO_DIR/current" ] || FRESH=1   # no theme applied yet: a first install
KEEP_MONITORS=""
if [ -d "$HYPR" ] && [ ! -f "$HYPR/retro/settings.lua" ]; then
  backup "$HYPR"
  # Keep the monitor layout: KoolDots keeps yours in UserConfigs/monitors.lua (its own monitors.lua is generated)
  for m in "$HYPR/UserConfigs/monitors.lua" "$HYPR/monitors.lua"; do
    grep -q 'hl.monitor(' "$m" 2>/dev/null || continue
    KEEP_MONITORS="$(mktemp)"
    { echo "-- Your monitors, carried over from your previous config ($m). install.sh never overwrites this file."
      grep -v '^[[:space:]]*mirror = "0",\?$' "$m"; } > "$KEEP_MONITORS"   # KoolDots writes mirror = "0" for "no mirror"
    break
  done
  if [ -f "$HYPR/hyprlock.conf" ] && ! ours "$HYPR/hyprlock.conf"; then
    cp -f "$HYPR/hyprlock.conf" "$RETRO_DIR/hyprlock.conf.orig"   # retro-theme --restore-lock
  fi
  rm -rf "$HYPR"
  say "Your previous Hyprland config is in the backup: $BACKUP/.config/hypr"
fi
mkdir -p "$HYPR/retro" "$HYPR/generated" "$HYPR/rofi/themes" "$HYPR/waybar/configs" "$HYPR/waybar/style" "$HYPR/sounds"
cp -f "$HERE/hypr/hyprland.lua" "$HERE/hypr/hypridle.conf" "$HYPR/"
cp -f "$HERE"/hypr/retro/*.lua "$HYPR/retro/"
cp -f "$HERE/hypr/rofi/config.rasi" "$HYPR/rofi/"
[ -n "$KEEP_MONITORS" ] && { mv "$KEEP_MONITORS" "$HYPR/monitors.lua"; say "Kept your monitor layout in $HYPR/monitors.lua"; }
for f in monitors.lua user.lua; do [ -f "$HYPR/$f" ] || cp "$HERE/hypr/$f" "$HYPR/$f"; done   # yours, never overwritten
# A first install starts current: older installs' migrations (retro-orbit update) don't apply to it
if [ "$FRESH" = 1 ] && [ -d "$HERE/migrations" ]; then
  MIG_DONE="${XDG_STATE_HOME:-$HOME/.local/state}/retro-orbit/migrations"; mkdir -p "$MIG_DONE"
  for m in "$HERE"/migrations/*.sh; do [ -e "$m" ] && touch "$MIG_DONE/$(basename "$m")"; done
fi

# kitty.conf: ours (a Retro Orbit one is kept, with your edits); anything else is backed up first
if ! ours "$CFG/kitty/kitty.conf"; then
  backup "$CFG/kitty/kitty.conf"
  mkdir -p "$CFG/kitty"; cp -f "$HERE/config/kitty/kitty.conf" "$CFG/kitty/kitty.conf"
fi
mkdir -p "$CFG/kitty/themes"
# swaync config: installed once (retro-theme adds its notification sound hook to it later)
if [ ! -f "$RETRO_DIR/.swaync-installed" ]; then
  backup "$CFG/swaync/config.json"
  mkdir -p "$CFG/swaync"; cp -f "$HERE/config/swaync/config.json" "$CFG/swaync/config.json"
  touch "$RETRO_DIR/.swaync-installed"
fi

# ------------------------------------------------------------------
# Install the theme engine
# ------------------------------------------------------------------
rm -rf "$RETRO_DIR/templates" "$RETRO_DIR/themes"
mkdir -p "$RETRO_DIR/wallpapers"
rm -rf "$RETRO_DIR/wlogout"
cp -r "$HERE/themes" "$HERE/templates" "$HERE/zsh" "$HERE/wlogout" "$RETRO_DIR/"
# a Custom theme (retro-theme --from-wallpaper) lives in custom/; themes/ was just replaced, so put it back
[ -f "$RETRO_DIR/custom/custom.palette" ] && cp -f "$RETRO_DIR/custom/custom.palette" "$RETRO_DIR/themes/"
cp "$HERE"/wallpapers/*.png "$RETRO_DIR/wallpapers/"
rm -rf "$RETRO_DIR/lib"; cp -r "$HERE/lib" "$RETRO_DIR/"
rm -rf "$RETRO_DIR/bin"; cp -r "$HERE/bin" "$RETRO_DIR/"; chmod +x "$RETRO_DIR"/bin/*.sh "$RETRO_DIR/bin/retro-orbit"
cp "$HERE/menu.tsv" "$HERE/webapps.list" "$HERE/VERSION" "$RETRO_DIR/"   # the SUPER+SPACE menu, web apps it offers, the version
rm -rf "$RETRO_DIR/animations"; cp -r "$HERE/animations" "$RETRO_DIR/"
cp "$HERE/retro-theme.sh" "$HERE/sddm-apply.sh" "$HERE/boot-apply.sh" "$HERE/boot-sync.sh" "$HERE/snapshots-apply.sh" "$RETRO_DIR/"
cp "$HERE/live-wallpaper.sh" "$RETRO_DIR/"; chmod +x "$RETRO_DIR/live-wallpaper.sh"
# a running watcher keeps the old code in memory: restart it on the new file
if pkill -f 'retro-orbit/live-wallpaper.sh daemon' 2>/dev/null && [ -f "$RETRO_DIR/.live-enabled" ]; then
  setsid -f "$RETRO_DIR/live-wallpaper.sh" daemon >/dev/null 2>&1 </dev/null
fi
cp "$HERE/fuel-alerts.sh" "$RETRO_DIR/"; chmod +x "$RETRO_DIR/fuel-alerts.sh"
cp "$HERE/launcher.sh" "$RETRO_DIR/"; chmod +x "$RETRO_DIR/launcher.sh"
cp "$HERE/clipboard.sh" "$RETRO_DIR/"; chmod +x "$RETRO_DIR/clipboard.sh"
cp --remove-destination "$HERE/bar-autohide.sh" "$RETRO_DIR/"; chmod +x "$RETRO_DIR/bar-autohide.sh"   # new file: a running watcher keeps reading the old one
rm -rf "$RETRO_DIR/widgets"; cp -r "$HERE/widgets" "$RETRO_DIR/"   # desktop widgets (retro-theme --widgets on)
rm -rf "$RETRO_DIR/panels"; cp -r "$HERE/panels" "$RETRO_DIR/"     # control center and workspace overview (Quickshell)
rm -rf "$RETRO_DIR/wallpapers/live"; cp -r "$HERE/wallpapers/live" "$RETRO_DIR/wallpapers/"
rm -rf "${XDG_CACHE_HOME:-$HOME/.cache}/retro-orbit/live"   # loops built by older versions; premade ones ship in wallpapers/live
rm -rf "$RETRO_DIR/systemd"; cp -r "$HERE/systemd" "$RETRO_DIR/"
rm -rf "$RETRO_DIR/boot" "$RETRO_DIR/extras"; cp -r "$HERE/boot" "$HERE/extras" "$RETRO_DIR/"
rm -f "$RETRO_DIR/badge"   # the MK2/MK3 choice is gone: every screen shows the ORBIT badge
# Design: new age (the files above) or retro (btop / ASCII-art look); `retro-theme --design retro` picks it
DESIGN="$(tr -cd 'a-z-' 2>/dev/null < "$RETRO_DIR/design" || true)"
if [ "$DESIGN" = "retro" ] && [ -d "$HERE/variants/retro" ]; then
  cp -r "$HERE/variants/retro/." "$RETRO_DIR/"
  say "Design: retro"
fi
chmod +x "$RETRO_DIR/retro-theme.sh"
mkdir -p "$HOME/.local/bin"
ln -sf "$RETRO_DIR/retro-theme.sh" "$HOME/.local/bin/retro-theme"
ln -sf "$RETRO_DIR/bin/retro-orbit" "$HOME/.local/bin/retro-orbit"

# ------------------------------------------------------------------
# Shell: retro-theme on PATH, starship prompt
# ------------------------------------------------------------------
ZSHRC="$HOME/.zshrc"
[ -f "$ZSHRC" ] || printf '# ~/.zshrc (created by Retro Orbit)\nHISTFILE=~/.zsh_history\nHISTSIZE=10000\nSAVEHIST=10000\nsetopt share_history\nautoload -Uz compinit && compinit\n' > "$ZSHRC"
for rc in "$ZSHRC" "$HOME/.bashrc"; do
  if [ -f "$rc" ] && ! grep -q 'retro-orbit: .local/bin' "$rc"; then
    backup "$rc"
    printf '\n# retro-orbit: .local/bin on PATH for the retro-theme command\ncase ":$PATH:" in *":$HOME/.local/bin:"*) ;; *) export PATH="$HOME/.local/bin:$PATH" ;; esac\n' >> "$rc"
  fi
done
if ! grep -q 'retro-orbit: starship' "$ZSHRC"; then
  backup "$ZSHRC"
  printf '\n# retro-orbit: starship prompt (replaces an oh-my-zsh theme when installed)\nif command -v starship >/dev/null; then ZSH_THEME=""; eval "$(starship init zsh)"; fi\n' >> "$ZSHRC"
fi

# ------------------------------------------------------------------
# Defaults, applied once: solid windows, docking animations
# ------------------------------------------------------------------
if [ ! -f "$RETRO_DIR/.opacity-offered" ]; then
  RETRO_DIR="$RETRO_DIR" "$RETRO_DIR/retro-theme.sh" --opacity solid >/dev/null 2>&1 || true
  touch "$RETRO_DIR/.opacity-offered"
  say "Windows: 100% opaque (undo: retro-theme --opacity default)"
fi
if [ ! -f "$RETRO_DIR/.animations-offered" ]; then
  RETRO_DIR="$RETRO_DIR" "$RETRO_DIR/retro-theme.sh" --animations >/dev/null 2>&1 || true
  touch "$RETRO_DIR/.animations-offered"
  say "Window animations: Retro Orbit - Docking (undo: retro-theme --restore-animations)"
fi

"$RETRO_DIR/retro-theme.sh" --render >/dev/null
"$RETRO_DIR/retro-theme.sh" "$THEME"

# Already inside Hyprland: load the new config and start what a login would start
if [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
  hyprctl reload >/dev/null 2>&1 || true
  pgrep -x swaync >/dev/null || setsid -f swaync >/dev/null 2>&1 || true
  pkill -f 'retro-orbit/fuel-alerts.sh daemon' 2>/dev/null || true
  [ -f "$RETRO_DIR/.fuel-off" ] || setsid -f "$RETRO_DIR/fuel-alerts.sh" daemon >/dev/null 2>&1 || true
  # Widgets / blackout: a running supervisor keeps the old run.sh in memory, so restart it on the new files
  if [ -f "$RETRO_DIR/.widgets-on" ] || [ -f "$RETRO_DIR/.blackout-on" ]; then
    pkill -f 'retro-orbit/widgets/run.sh' 2>/dev/null || true
    pkill -f 'qs -p .*retro-orbit/widgets' 2>/dev/null || true
    command -v qs >/dev/null 2>&1 && setsid -f "$RETRO_DIR/widgets/run.sh" >/dev/null 2>&1
  fi
fi
say "Done. Liftoff."
if [ -z "${RETRO_FROM_SETUP:-}" ]; then
  [ -f "$RETRO_DIR/.login-enabled" ] || say "Optional: theme the login screen (asks for your password):  retro-theme --login"
  [ -f "$RETRO_DIR/.apps-enabled" ] || say "Optional: GTK/Qt apps in the theme colors (asks for your password):  retro-theme --apps"
  [ -f "$RETRO_DIR/.boot-enabled" ] || say "Optional: theme the GRUB menu and boot splash (asks for your password):  retro-theme --boot"
  [ -f "$RETRO_DIR/.spotify-enabled" ] || say "Optional: theme the Spotify desktop app (needs Spicetify):  retro-theme --spotify"
fi
say "Keys: SUPER+SPACE the Retro Orbit menu · SUPER+D apps · SUPER+H all keybinds"
say "Switch themes: SUPER+SPACE → Appearance → Theme, or: retro-theme red-planet (open a new terminal first)"
