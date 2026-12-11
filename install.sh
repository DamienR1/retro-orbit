#!/usr/bin/env bash
# Retro Orbit — installer for KoolDots (JaKooLit / LinuxBeginnings Hyprland-Dots, Lua config)
#   ./install.sh [orbit|expedition|red-planet]
# Files it changes are backed up to ~/.config/retro-orbit-backup-<timestamp>/

set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CFG="${XDG_CONFIG_HOME:-$HOME/.config}"
HYPR="$CFG/hypr"
RETRO_DIR="$CFG/retro-orbit"
BACKUP="$CFG/retro-orbit-backup-$(date +%Y%m%d-%H%M%S)"
THEME="${1:-orbit}"

say()  { printf '\033[38;2;232;116;44m::\033[0m %s\n' "$*"; }
warn() { printf '\033[38;2;200;69;44m!!\033[0m %s\n' "$*"; }

backup() {
  local p="$1"
  if [ -e "$p" ] || [ -L "$p" ]; then
    local rel="${p#$HOME/}"
    mkdir -p "$BACKUP/$(dirname "$rel")"
    cp -aP "$p" "$BACKUP/$rel"
  fi
}

if [ ! -d "$HYPR/waybar/configs" ] || [ ! -d "$HYPR/rofi" ]; then
  warn "KoolDots not found (expected ~/.config/hypr/waybar/configs and ~/.config/hypr/rofi)."
  warn "Run the full setup instead — it installs Hyprland + KoolDots first:"
  warn "  curl -fsSL https://raw.githubusercontent.com/DamienR1/retro-orbit/main/setup.sh | bash"
  exit 1
fi

mkdir -p "$BACKUP"
say "Backups go to $BACKUP"

# ------------------------------------------------------------------
# Clean up anything the first Retro Orbit version left behind
# ------------------------------------------------------------------
OLD_BACKUP="$(ls -d "$CFG"/retro-orbit-backup-* 2>/dev/null | grep -v "$BACKUP" | sort | head -n1 || true)"

# 1) A hyprland.conf v1 created next to the Lua config
if [ -f "$HYPR/hyprland.conf" ] && grep -q 'RetroOrbit.conf' "$HYPR/hyprland.conf"; then
  backup "$HYPR/hyprland.conf"
  sed -i '/Retro Orbit (keep last/d; /RetroOrbit\.conf/d' "$HYPR/hyprland.conf"
  if [ -f "$HYPR/hyprland.lua" ] && ! grep -qv '^[[:space:]]*$' "$HYPR/hyprland.conf"; then
    rm -f "$HYPR/hyprland.conf"
    say "Removed the stray hyprland.conf the first version created"
  fi
fi
rm -f "$HYPR/UserConfigs/RetroOrbit.conf"

# 2) Files v1 put in the old (unused) ~/.config/waybar, rofi and kitty folders
for f in "$CFG/waybar/config" "$CFG/waybar/style.css" "$CFG/rofi/config.rasi"; do
  if [ -n "$OLD_BACKUP" ] && [ -e "$OLD_BACKUP/${f#$HOME/}" -o -L "$OLD_BACKUP/${f#$HOME/}" ]; then
    rm -f "$f"; cp -aP "$OLD_BACKUP/${f#$HOME/}" "$f"
  elif [ -L "$f" ] && readlink "$f" | grep -q 'Retro'; then
    rm -f "$f"
  fi
done
rm -f "$CFG/waybar/configs/[TOP] Retro Orbit" "$CFG/waybar/style/[Retro] Orbit.css" \
      "$CFG/rofi/themes/RetroOrbit.rasi" "$CFG/kitty/retro-orbit.conf"
for k in "$CFG/kitty/kitty.conf" "$HYPR/UserConfigs/kitty.conf"; do
  [ -f "$k" ] && sed -i '/# Retro Orbit (keep last/d; /^include retro-orbit\.conf$/d' "$k"
done

# ------------------------------------------------------------------
# Install the theme engine
# ------------------------------------------------------------------
rm -rf "$RETRO_DIR/templates" "$RETRO_DIR/themes"
mkdir -p "$RETRO_DIR/wallpapers"
rm -rf "$RETRO_DIR/wlogout"
cp -r "$HERE/themes" "$HERE/templates" "$HERE/zsh" "$HERE/wlogout" "$RETRO_DIR/"
cp "$HERE"/wallpapers/*.png "$RETRO_DIR/wallpapers/"
rm -rf "$RETRO_DIR/lib"; cp -r "$HERE/lib" "$RETRO_DIR/"
cp "$HERE/retro-theme.sh" "$HERE/sddm-apply.sh" "$HERE/boot-apply.sh" "$HERE/boot-sync.sh" "$HERE/snapshots-apply.sh" "$RETRO_DIR/"
cp "$HERE/live-wallpaper.sh" "$RETRO_DIR/"; chmod +x "$RETRO_DIR/live-wallpaper.sh"
cp "$HERE/fuel-alerts.sh" "$RETRO_DIR/"; chmod +x "$RETRO_DIR/fuel-alerts.sh"
cp "$HERE/launcher.sh" "$RETRO_DIR/"; chmod +x "$RETRO_DIR/launcher.sh"
cp "$HERE/clipboard.sh" "$RETRO_DIR/"; chmod +x "$RETRO_DIR/clipboard.sh"
cp --remove-destination "$HERE/bar-autohide.sh" "$RETRO_DIR/"; chmod +x "$RETRO_DIR/bar-autohide.sh"   # new file: a running watcher keeps reading the old one
rm -rf "$RETRO_DIR/widgets"; cp -r "$HERE/widgets" "$RETRO_DIR/"   # desktop widgets (retro-theme --widgets on)
rm -rf "$RETRO_DIR/wallpapers/live"; cp -r "$HERE/wallpapers/live" "$RETRO_DIR/wallpapers/"
rm -rf "${XDG_CACHE_HOME:-$HOME/.cache}/retro-orbit/live"   # rebuild star loops from the new layers
rm -rf "$RETRO_DIR/systemd"; cp -r "$HERE/systemd" "$RETRO_DIR/"
rm -rf "$RETRO_DIR/boot" "$RETRO_DIR/extras"; cp -r "$HERE/boot" "$HERE/extras" "$RETRO_DIR/"
# Mission badge: MK3 by default; `retro-theme --badge mk2` (or setup's --badge) picks another set
BADGE="$(tr -cd 'a-z0-9' < "$RETRO_DIR/badge" 2>/dev/null || true)"
if [ -n "$BADGE" ] && [ "$BADGE" != "mk3" ] && [ -d "$HERE/variants/$BADGE" ]; then
  cp -r "$HERE/variants/$BADGE/." "$RETRO_DIR/"
  say "Mission badge: ${BADGE^^}"
fi
# Design: new age (the files above) or retro (btop / ASCII-art look); `retro-theme --design retro` picks it
DESIGN="$(tr -cd 'a-z-' < "$RETRO_DIR/design" 2>/dev/null || true)"
if [ "$DESIGN" = "retro" ] && [ -d "$HERE/variants/retro" ]; then
  cp -r "$HERE/variants/retro/." "$RETRO_DIR/"
  [ -n "$BADGE" ] && [ -d "$HERE/variants/retro-$BADGE" ] && cp -r "$HERE/variants/retro-$BADGE/." "$RETRO_DIR/"
  say "Design: retro"
fi
chmod +x "$RETRO_DIR/retro-theme.sh"
mkdir -p "$HOME/.local/bin"
ln -sf "$RETRO_DIR/retro-theme.sh" "$HOME/.local/bin/retro-theme"

# Back up what the switch is about to change
backup "$HYPR/waybar/config"
backup "$HYPR/waybar/style.css"
backup "$HYPR/rofi/config.rasi"
backup "$HYPR/UserConfigs/kitty.conf"
backup "$HYPR/hyprlock.conf"

# Make the "retro-theme" command available in new terminals (~/.local/bin on PATH)
for rc in "$HOME/.zshrc" "$HOME/.bashrc"; do
  if [ -f "$rc" ] && ! grep -q 'retro-orbit: .local/bin' "$rc"; then
    backup "$rc"
    printf '\n# retro-orbit: .local/bin on PATH for the retro-theme command\ncase ":$PATH:" in *":$HOME/.local/bin:"*) ;; *) export PATH="$HOME/.local/bin:$PATH" ;; esac\n' >> "$rc"
  fi
done

# White username in the agnosterzak zsh prompt (loads after oh-my-zsh)
ZSHRC="$HOME/.zshrc"
if [ -f "$ZSHRC" ] && ! grep -q 'retro-orbit/zsh/prompt.zsh' "$ZSHRC"; then
  backup "$ZSHRC"
  printf '\n# Retro Orbit: white username in the prompt\n[ -f "$HOME/.config/retro-orbit/zsh/prompt.zsh" ] && source "$HOME/.config/retro-orbit/zsh/prompt.zsh"\n' >> "$ZSHRC"
  say "Prompt: username is white on its yellow block (new terminals)"
fi

# Starship prompt in the theme's colors, when starship is installed (retro-theme writes ~/.config/starship.toml)
if [ -f "$ZSHRC" ] && ! grep -q 'retro-orbit: starship' "$ZSHRC"; then
  backup "$ZSHRC"
  printf '\n# retro-orbit: starship prompt (replaces the oh-my-zsh theme when installed)\nif command -v starship >/dev/null; then ZSH_THEME=""; eval "$(starship init zsh)"; fi\n' >> "$ZSHRC"
fi

# Login: put the Retro palette + window borders back after KoolDots' wallpaper pass
USTART="$HYPR/UserConfigs/user_startup.lua"
if [ -f "$USTART" ] && ! grep -q 'retro-theme.sh --startup' "$USTART"; then
  if grep -q '^local startup_commands = {' "$USTART"; then
    backup "$USTART"
    sed -i '0,/^local startup_commands = {/s||local startup_commands = {\n  "$HOME/.config/retro-orbit/retro-theme.sh --startup", -- Retro Orbit: palette + borders at login|' "$USTART"
    say "Login: Retro border colors now come back after every reboot"
  else
    warn "Couldn't find the startup list in user_startup.lua — border colors may reset at login (run: retro-theme --reapply)"
  fi
fi

# Wake from sleep: hypridle re-runs KoolDots' wallpaper restore (which recolors the borders
# from the wallpaper), so put the Retro palette + borders back right after it.
HIDLE="$HYPR/hypridle.conf"
if [ -f "$HIDLE" ] && grep -q 'scripts/WallpaperDaemon.sh' "$HIDLE" && ! grep -q 'retro-theme.sh --startup' "$HIDLE"; then
  backup "$HIDLE"
  sed -i 's|\(\$HOME/\.config/hypr/scripts/WallpaperDaemon\.sh\)|\1; $HOME/.config/retro-orbit/retro-theme.sh --startup \&|g' "$HIDLE"
  if command -v systemctl >/dev/null 2>&1 && systemctl --user is-active --quiet hypridle.service 2>/dev/null; then
    systemctl --user restart hypridle.service >/dev/null 2>&1 || true
  elif pgrep -x hypridle >/dev/null 2>&1; then
    pkill -x hypridle; sleep 0.3; setsid -f hypridle >/dev/null 2>&1 || true
  fi
  say "Wake from sleep: Retro border colors now come back after the laptop wakes"
fi

# Drifting-star wallpaper (optional; setup asks): its watcher runs at login only while it's on
if [ -f "$RETRO_DIR/.live-enabled" ]; then
  RETRO_QUIET=1 RETRO_DIR="$RETRO_DIR" "$RETRO_DIR/live-wallpaper.sh" on >/dev/null 2>&1 || true
else
  [ -f "$USTART" ] && sed -i '/live-wallpaper\.sh daemon/d' "$USTART"
  pkill -f 'retro-orbit/live-wallpaper.sh daemon' 2>/dev/null || true
fi

# Fuel alerts: low-battery warnings at 20% / 10% and a "docked" chime on the charger
if [ -f "$USTART" ] && ! grep -q 'fuel-alerts.sh daemon' "$USTART" && grep -q '^local startup_commands = {' "$USTART"; then
  sed -i '0,/^local startup_commands = {/s||local startup_commands = {\n  "$HOME/.config/retro-orbit/fuel-alerts.sh daemon", -- Retro Orbit: low-battery alerts + docking chime|' "$USTART"
fi
pkill -f 'retro-orbit/fuel-alerts.sh daemon' 2>/dev/null || true
if [ -n "${WAYLAND_DISPLAY:-}" ]; then setsid -f "$RETRO_DIR/fuel-alerts.sh" daemon >/dev/null 2>&1 || true; fi
say "Fuel alerts: warnings at 20% and 10%, chime when you plug in (hear them: retro-theme --fuel test)"

# 12H/24H clock: KoolDots' toggle (Quick Settings) also updates the Retro bar clocks
TWT="$HYPR/scripts/ToggleWaybarTime.sh"
if [ -f "$TWT" ] && ! grep -q 'retro-theme.sh --clock-sync' "$TWT" && grep -q '^restart_waybar$' "$TWT"; then
  backup "$TWT"
  sed -i 's|^restart_waybar$|"$HOME/.config/retro-orbit/retro-theme.sh" --clock-sync >/dev/null 2>\&1 \|\| true  # Retro Orbit clocks\nrestart_waybar|' "$TWT"
fi

# KoolDots' own theme tools (wallpaper picker, rainbow borders, waybar/rofi/kitty/wlogout/animation
# menus) rewrite what Retro Orbit sets — turn them off unless you turned them back on.
if [ ! -f "$RETRO_DIR/.kooldots-tools-on" ]; then
  backup "$HYPR/UserConfigs/user_keybinds.lua"
  RETRO_DIR="$RETRO_DIR" "$HERE/retro-theme.sh" --kooldots-tools off >/dev/null 2>&1 \
    && say "KoolDots' theme tools: off (SUPER+W and SUPER+ALT+B open Retro Orbit menus; undo: retro-theme --kooldots-tools on)" \
    || warn "Couldn't turn off KoolDots' theme tools (retry: retro-theme --kooldots-tools off)"
fi

# Leftovers from older versions: launcher sound entry, OpenRGB option
rm -f "${XDG_DATA_HOME:-$HOME/.local/share}/applications/retro-orbit-sounds.desktop" \
      "$RETRO_DIR/.rgb-enabled" "$RETRO_DIR/.rgb-offered" "$RETRO_DIR/rgb-style"

# Solid windows (100% opacity) by default, once; undo: retro-theme --opacity default
if [ ! -f "$RETRO_DIR/.opacity-offered" ]; then
  backup "$HYPR/UserConfigs/user_window_rules.lua"
  backup "$HYPR/UserConfigs/user_decorations.lua"
  RETRO_DIR="$RETRO_DIR" "$HERE/retro-theme.sh" --opacity solid >/dev/null 2>&1 || true
  touch "$RETRO_DIR/.opacity-offered"
  say "Windows: 100% opaque (undo: retro-theme --opacity default)"
fi

# Window animations: add the docking preset to the KoolDots Animations menu and use it once
mkdir -p "$HYPR/animations"
cp -f "$HERE/animations/Retro Orbit - Docking.lua" "$HYPR/animations/"
if [ ! -f "$RETRO_DIR/.animations-offered" ]; then
  backup "$HYPR/UserConfigs/user_animations.lua"
  RETRO_DIR="$RETRO_DIR" "$HERE/retro-theme.sh" --animations >/dev/null 2>&1 || true
  touch "$RETRO_DIR/.animations-offered"
  say "Window animations: Retro Orbit - Docking (undo: retro-theme --restore-animations)"
fi

# Display: earlier versions pinned the built-in screen to scale 1 in UserConfigs/monitors.lua.
# That rule made KoolDots' display settings (SUPER+ALT+D / nwg-displays) treat the file as
# hand-written and refuse to save, and it forced the scale back. KoolDots now restores your
# layout after the lid opens itself, so take the rule out.
UMON="$HYPR/UserConfigs/monitors.lua"
if [ -f "$UMON" ] && grep -q 'Retro Orbit: built-in screen scale' "$UMON"; then
  backup "$UMON"
  python3 - "$UMON" <<'PY'
import re, sys
p = sys.argv[1]; s = open(p).read()
s = re.sub(r'\n*-- Retro Orbit: built-in screen scale\..*?\n\}\)\n?', '\n', s, flags=re.S)
open(p, "w").write(s.rstrip("\n") + "\n")
PY
  say "Display: removed the old scale-1 pin, so the display settings can save your changes again"
fi

"$RETRO_DIR/retro-theme.sh" --render >/dev/null
say "Added to the KoolDots pickers:"
say "  Waybar layout (SUPER+ALT+B):  new age: Orbit, Islands, Patches, Split · retro: Btop, Panels"
say "  Waybar style  (SUPER+CTRL+B): Retro-Orbit, -Expedition, -Red-Planet, -Nebula, -Aurora, -Earthrise, -Solar, -Stardust, -Eclipse"
say "  Rofi theme    (SUPER+CTRL+R): all nine"
say "  Kitty theme   (SUPER+CTRL+K): all nine"
say "  Wallpapers    (SUPER+W):      all nine"
say "  Wlogout theme picker:         all nine"
say "  Lock screen: follows the active Retro theme (original saved; retro-theme --restore-lock)"

"$RETRO_DIR/retro-theme.sh" "$THEME"

# Widgets / blackout: a running supervisor keeps the old run.sh in memory, so restart it on the new files
if [ -f "$RETRO_DIR/.widgets-on" ] || [ -f "$RETRO_DIR/.blackout-on" ]; then
  pkill -f 'retro-orbit/widgets/run.sh' 2>/dev/null || true
  pkill -f 'qs -p .*retro-orbit/widgets' 2>/dev/null || true
  command -v qs >/dev/null 2>&1 && setsid -f "$RETRO_DIR/widgets/run.sh" >/dev/null 2>&1
fi
say "Done. Liftoff."
if [ -z "${RETRO_FROM_SETUP:-}" ]; then
if [ ! -f "$RETRO_DIR/.login-enabled" ]; then
  say "Optional: theme the login screen too (asks for your password):"
  say "  ~/.config/retro-orbit/retro-theme.sh --login"
fi
if [ ! -f "$RETRO_DIR/.apps-enabled" ]; then
  say "Optional: make GTK/Qt apps (Thunar, pavucontrol, …) use the theme colors (asks for your password):"
  say "  ~/.config/retro-orbit/retro-theme.sh --apps"
fi
if [ ! -f "$RETRO_DIR/.boot-enabled" ]; then
  say "Optional: theme the GRUB menu and boot splash (asks for your password):"
  say "  ~/.config/retro-orbit/retro-theme.sh --boot"
else
  say "Boot screens: run  retro-theme --boot  once to bring their artwork up to this version"
fi
if [ ! -f "$RETRO_DIR/.spotify-enabled" ]; then
  say "Optional: theme the Spotify desktop app (needs Spicetify):  retro-theme --spotify"
fi
say "Discord: Vesktop / Vencord get the Retro Orbit theme automatically (Settings → Themes)"
say "Optional: animate the wallpaper — drifting stars (new age) or the turning ASCII planet (retro); plays only on the charger:"
say "  ◐ menu → Animate, or: retro-theme --live on"
fi
say "Switch everything at once: the ◐ button at the right end of the bar, or: retro-theme red-planet"
say "(open a new terminal first so the retro-theme command is found)"
