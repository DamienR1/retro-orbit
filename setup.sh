#!/usr/bin/env bash
# Retro Orbit — one command, from a fresh Arch install to the finished rice
#
#   curl -fsSL https://raw.githubusercontent.com/DamienR1/retro-orbit/main/setup.sh | bash
#   curl -fsSL https://raw.githubusercontent.com/DamienR1/retro-orbit/main/setup.sh | bash -s -- red-planet
#
# What it does:
#   1. If Hyprland + KoolDots aren't installed yet, runs the KoolDots Arch-Hyprland installer for you
#      (it's interactive — this script tells you which answers to pick).
#   2. Installs / updates Retro Orbit and applies your theme.
#   3. Offers each optional extra (login screen, apps, boot screens, drifting stars, Spotify, Steam, RGB lights, orbit-fetch).
#
# Running it again updates Retro Orbit and keeps your current theme; it only asks about extras
# you haven't set up yet.
#
# Options (after "bash -s --"):  <theme>   --yes (accept every extra)   --no-extras   --skip-hyprland
#                                --badge=mk2 (mission badge text; default mk3)

set -euo pipefail

REPO="${RETRO_REPO:-https://github.com/DamienR1/retro-orbit.git}"
HYPR_INSTALLER="${RETRO_HYPR_INSTALLER:-https://github.com/LinuxBeginnings/Arch-Hyprland.git}"
SRC="$HOME/.local/share/retro-orbit"
CFG="${XDG_CONFIG_HOME:-$HOME/.config}"
RETRO_DIR="$CFG/retro-orbit"
THEME=""; YES=0; EXTRAS=1; SKIP_HYPR=0; BADGE=""
for a in "$@"; do
  case "$a" in
    --badge=*) BADGE="${a#--badge=}" ;;
    --yes|-y) YES=1 ;;
    --no-extras) EXTRAS=0 ;;
    --skip-hyprland) SKIP_HYPR=1 ;;
    -*) echo "Unknown option $a"; exit 1 ;;
    *) THEME="$a" ;;
  esac
done

c()    { printf '\033[38;2;232;116;44m%s\033[0m' "$*"; }
say()  { printf '%s %s\n' "$(c '::')" "$*"; }
head_() { printf '\n%s\n' "$(c "── $* ──")"; }
warn() { printf '\033[38;2;200;69;44m!!\033[0m %s\n' "$*"; }

# Questions read from the keyboard even when this script is piped from curl
TTY=""; { : </dev/tty; } 2>/dev/null && TTY=/dev/tty
ask() {  # ask "question" default(y/n) → 0 for yes
  local q="$1" def="${2:-y}" ans hint="[Y/n]"
  [ "$def" = n ] && hint="[y/N]"
  [ "$YES" = 1 ] && { say "$q $hint y"; return 0; }
  [ -z "$TTY" ] && return 1          # no keyboard: skip extras (they're listed at the end)
  printf '%s %s %s ' "$(c '??')" "$q" "$hint"; read -r ans <"$TTY" || ans=""
  ans="${ans:-$def}"; [[ "$ans" =~ ^[Yy] ]]
}
aur() {  # aur <pkg…> — install from the AUR with whichever helper KoolDots set up
  local h=""; command -v yay >/dev/null 2>&1 && h=yay; [ -z "$h" ] && command -v paru >/dev/null 2>&1 && h=paru
  [ -n "$h" ] || { warn "No AUR helper (yay/paru) found — skipping $*"; return 1; }
  "$h" -S --needed --noconfirm "$@"
}

# ------------------------------------------------------------------ checks
[ "$(id -u)" -ne 0 ] || { warn "Run this as your normal user (not root / sudo). It asks for your password when needed."; exit 1; }
command -v pacman >/dev/null 2>&1 || { warn "This is made for Arch Linux (pacman not found)."; exit 1; }
cd "$HOME"

head_ "Retro Orbit setup"
if ! command -v git >/dev/null 2>&1 || ! command -v curl >/dev/null 2>&1; then
  say "Installing git and curl…"
  sudo pacman -S --needed --noconfirm git curl
fi

# ------------------------------------------------------------------ 1. Hyprland + KoolDots
have_kooldots() { [ -d "$CFG/hypr/waybar/configs" ] && [ -d "$CFG/hypr/rofi" ]; }
if ! have_kooldots && [ "$SKIP_HYPR" = 0 ]; then
  head_ "Step 1 of 3 — Hyprland + KoolDots"
  say "Hyprland and the KoolDots desktop aren't installed yet. Retro Orbit is built on top of them."
  say "The KoolDots installer is interactive. Recommended answers:"
  cat <<'TIPS'
     • AUR helper ............ yay
     • SDDM (login screen) ... yes   (+ SDDM theme: yes — Retro Orbit restyles it later)
     • GTK themes ............ yes
     • Bluetooth, Thunar ..... yes
     • zsh + oh-my-zsh ....... yes
     • Nvidia ................ only if this computer has an Nvidia card
     • Pre-configured dots ... YES (this is KoolDots — Retro Orbit needs it)
     • Anything else ......... your choice
   Back up first if this isn't a fresh install. It takes 15–40 minutes.
TIPS
  if ask "Install Hyprland + KoolDots now?" y; then
    [ -n "$TTY" ] || { warn "The KoolDots installer needs a keyboard — run this command in a terminal."; exit 1; }
    sudo pacman -S --needed --noconfirm base-devel
    if [ -d "$HOME/Arch-Hyprland/.git" ]; then git -C "$HOME/Arch-Hyprland" pull --ff-only || true
    else rm -rf "$HOME/Arch-Hyprland"; git clone --depth=1 "$HYPR_INSTALLER" "$HOME/Arch-Hyprland"; fi
    ( cd "$HOME/Arch-Hyprland" && chmod +x install.sh && ./install.sh <"$TTY" ) || warn "The KoolDots installer reported a problem."
    if ! have_kooldots; then
      warn "KoolDots still isn't in ~/.config/hypr. Run the installer again and answer YES to the pre-configured dots:"
      warn "  cd ~/Arch-Hyprland && ./install.sh     then run this setup command again."
      exit 1
    fi
    FRESH_HYPR=1
  else
    say "OK — install it later and run this command again."; exit 0
  fi
elif ! have_kooldots; then
  warn "KoolDots not found in ~/.config/hypr (and --skip-hyprland was given)."; exit 1
fi

# ------------------------------------------------------------------ 2. Retro Orbit
head_ "Step 2 of 3 — Retro Orbit"
if [ -d "$SRC/.git" ]; then
  say "Updating Retro Orbit…"; git -C "$SRC" pull --ff-only
else
  say "Downloading Retro Orbit…"; mkdir -p "$(dirname "$SRC")"; git clone --depth 1 "$REPO" "$SRC"
fi
# Small things the theme engine uses (all in the official repos)
sudo pacman -S --needed --noconfirm python ffmpeg libnotify jq >/dev/null 2>&1 || warn "Couldn't install python/ffmpeg/libnotify/jq — some extras may not work."

[ -z "$THEME" ] && [ -f "$RETRO_DIR/current" ] && THEME="$(cat "$RETRO_DIR/current")"
if [ -z "$THEME" ]; then
  say "Themes: orbit (navy+orange) · expedition (blue+sunset) · red-planet · nebula (purple) · aurora (green) · earthrise (ocean+land) · solar (yellow) · stardust (pink) · eclipse (black+white)"
  if [ -n "$TTY" ] && [ "$YES" = 0 ]; then
    printf '%s Which theme to start with? [orbit] ' "$(c '??')"; read -r THEME <"$TTY" || THEME=""
  fi
  THEME="${THEME:-orbit}"
fi
if [ -n "$BADGE" ]; then mkdir -p "$RETRO_DIR"; printf '%s\n' "$BADGE" | tr 'A-Z' 'a-z' > "$RETRO_DIR/badge"; fi
( cd "$SRC" && RETRO_FROM_SETUP=1 bash ./install.sh "$THEME" )
RT="$RETRO_DIR/retro-theme.sh"

# ------------------------------------------------------------------ 3. extras
if [ "$EXTRAS" = 1 ]; then
  head_ "Step 3 of 3 — optional extras"
  asked=0
  if [ ! -f "$RETRO_DIR/.login-enabled" ]; then asked=1
    ask "Theme the login screen (SDDM)? (asks for your password)" y && { "$RT" --login <"${TTY:-/dev/null}" || warn "Login screen step failed — retry: retro-theme --login"; }
  fi
  if [ ! -f "$RETRO_DIR/.apps-enabled" ]; then asked=1
    ask "Make GTK/Qt apps (Thunar, settings, …) use the theme colors? (asks for your password)" y && { "$RT" --apps <"${TTY:-/dev/null}" || warn "Apps step failed — retry: retro-theme --apps"; }
  fi
  if [ ! -f "$RETRO_DIR/.boot-enabled" ]; then asked=1
    if [ -d /boot/grub ] || command -v grub-mkconfig >/dev/null 2>&1; then
      ask "Theme the boot menu (GRUB) and boot splash (Plymouth)? (asks for your password, ~1 min)" y && { "$RT" --boot <"${TTY:-/dev/null}" || warn "Boot step failed — retry: retro-theme --boot"; }
    else
      say "Boot screens: skipped (needs the GRUB boot loader)."
    fi
  fi
  # boot screens were set up with a different badge (or before badges were tracked): refresh them
  if [ -f "$RETRO_DIR/.boot-enabled" ] && \
     [ "$(cat "$RETRO_DIR/badge" 2>/dev/null || echo mk3)" != "$(cat "$RETRO_DIR/.boot-badge" 2>/dev/null || echo unknown)" ]; then asked=1
    ask "Update the boot menu and boot splash to the $(tr 'a-z' 'A-Z' < "$RETRO_DIR/badge" 2>/dev/null || echo MK3) badge? (asks for your password, ~1 min)" y && { "$RT" --boot <"${TTY:-/dev/null}" || warn "Boot step failed — retry: retro-theme --boot"; }
  fi
  if [ ! -f "$RETRO_DIR/.live-enabled" ] && [ ! -f "$RETRO_DIR/.live-offered" ]; then asked=1
    touch "$RETRO_DIR/.live-offered"
    if ask "Drifting stars behind the stripes? (plays only on the charger; installs mpvpaper from the AUR)" n; then
      command -v mpvpaper >/dev/null 2>&1 || aur mpvpaper || true
      "$RT" --live on || true
    fi
  fi
  if [ ! -f "$RETRO_DIR/.spotify-enabled" ] && [ ! -f "$RETRO_DIR/.spotify-offered" ]; then asked=1
    touch "$RETRO_DIR/.spotify-offered"
    if ask "Install Spotify with the Retro Orbit theme (Spicetify)?" n; then
      sudo pacman -S --needed --noconfirm spotify-launcher || true
      if ! command -v spicetify >/dev/null 2>&1 && [ ! -x "$HOME/.spicetify/spicetify" ]; then
        curl -fsSL https://raw.githubusercontent.com/spicetify/cli/main/install.sh | sh </dev/null || warn "Spicetify install failed"
      fi
      say "Last step for Spotify: open Spotify once, log in, quit it, then run:  retro-theme --spotify"
    fi
  fi
  STEAM_HOME=""
  for d in "$HOME/.local/share/Steam" "$HOME/.steam/steam"; do [ -d "$d/steamui" ] && STEAM_HOME="$d" && break; done
  if [ -n "$STEAM_HOME" ] && [ ! -f "$RETRO_DIR/.steam-enabled" ] && [ ! -f "$RETRO_DIR/.steam-offered" ]; then asked=1
    touch "$RETRO_DIR/.steam-offered"
    if [ -d /usr/lib/millennium ]; then
      ask "Theme Steam with Retro Orbit (Millennium is installed)?" y && { "$RT" --steam || warn "Steam step failed — retry: retro-theme --steam"; }
    elif ask "Theme Steam with Retro Orbit? (installs Millennium, the Steam theme loader; asks for your password)" n; then
      sudo pacman -S --needed --noconfirm jq >/dev/null 2>&1 || true
      if curl -fsSL https://raw.githubusercontent.com/SteamClientHomebrew/Millennium/main/scripts/install.sh | bash <"${TTY:-/dev/null}"; then
        "$RT" --steam || warn "Steam step failed — retry: retro-theme --steam"
      else
        warn "Millennium install failed — see https://docs.steambrew.app, then run: retro-theme --steam"
      fi
    fi
  fi
  if [ ! -f "$RETRO_DIR/.rgb-enabled" ] && [ ! -f "$RETRO_DIR/.rgb-offered" ]; then asked=1
    touch "$RETRO_DIR/.rgb-offered"
    if command -v openrgb >/dev/null 2>&1; then
      ask "Make your RGB lights (OpenRGB) follow the theme colors?" y && "$RT" --rgb on
    elif ask "Install OpenRGB so your PC's RGB lights follow the theme colors? (skip on PCs without RGB)" n; then
      if sudo pacman -S --needed --noconfirm openrgb; then
        "$RT" --rgb on
        say "OpenRGB: reboot once so it can see every device (RAM and motherboard lights need the i2c driver)."
      else
        warn "OpenRGB install failed — retry: sudo pacman -S openrgb, then retro-theme --rgb on"
      fi
    fi
  fi
  # orbit-fetch: pixel planet + system info when a terminal opens (github.com/DamienR1/orbit-fetch)
  ORBIT_FETCH_URL="https://raw.githubusercontent.com/DamienR1/orbit-fetch/main/setup.sh"
  if [ -x "$HOME/.local/bin/orbit-fetch" ]; then
    # already installed: keep it up to date along with Retro Orbit
    curl -fsSL "$ORBIT_FETCH_URL" | bash >/dev/null 2>&1 && say "orbit-fetch: up to date" || warn "orbit-fetch update failed — retry: curl -fsSL $ORBIT_FETCH_URL | bash"
  elif [ ! -f "$RETRO_DIR/.orbit-fetch-offered" ]; then asked=1
    touch "$RETRO_DIR/.orbit-fetch-offered"
    if ask "Install orbit-fetch (a pixel planet and system info when you open a terminal)?" y; then
      command -v fastfetch >/dev/null 2>&1 || sudo pacman -S --needed --noconfirm fastfetch || true
      if curl -fsSL "$ORBIT_FETCH_URL" | bash; then
        say "orbit-fetch installed: open a new terminal to see a planet."
      else
        warn "orbit-fetch install failed — retry: curl -fsSL $ORBIT_FETCH_URL | bash"
      fi
    fi
  fi
  [ "$asked" = 0 ] && say "All extras are already set up."
fi

# ------------------------------------------------------------------ done
head_ "Done — liftoff"
pending=""
[ -f "$RETRO_DIR/.login-enabled" ] || pending+=" --login"
[ -f "$RETRO_DIR/.apps-enabled" ]  || pending+=" --apps"
[ -f "$RETRO_DIR/.boot-enabled" ]  || pending+=" --boot"
[ -n "$pending" ] && say "Not set up yet (optional): $(for p in $pending; do printf 'retro-theme %s   ' "$p"; done)"
say "Switch themes: the ◐ button at the right end of the top bar, or  retro-theme <name>"
say "Discord (with Vencord or Vesktop) picks up the theme by itself — see the README if it doesn't."
say "Every command:  retro-theme --help   ·   Guide: https://github.com/DamienR1/retro-orbit"
if [ "${FRESH_HYPR:-0}" = 1 ]; then
  say "Hyprland was just installed: reboot now, log in on the Retro Orbit login screen, and enjoy."
else
  say "Open a new terminal so the  retro-theme  command is found."
fi
