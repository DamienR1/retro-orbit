#!/usr/bin/env bash
# Retro Orbit — one command, from a fresh Arch install to the finished rice
#
#   curl -fsSL https://raw.githubusercontent.com/DamienR1/retro-orbit/main/setup.sh | bash
#   curl -fsSL https://raw.githubusercontent.com/DamienR1/retro-orbit/main/setup.sh | bash -s -- red-planet
#
# What it does:
#   1. Installs Hyprland and everything the rice uses (pacman + a few AUR packages), the SDDM login
#      screen, and turns on the login manager. No questions, no KoolDots.
#   2. Installs / updates Retro Orbit and applies your theme and themes the login screen.
#   3. Offers each optional extra (apps, boot screens, drifting stars, Spotify, Discord, Steam, orbit-fetch / pokéfetch,
#      starship prompt, desktop widgets).
#
# Running it again updates Retro Orbit and keeps your current theme; it only asks about extras
# you haven't set up yet.
#
# Options (after "bash -s --"):  <theme>   --yes (accept every extra)   --no-extras   --skip-hyprland
#                                --reask (ask again about every optional extra you haven't turned on)

set -euo pipefail

REPO="${RETRO_REPO:-https://github.com/DamienR1/retro-orbit.git}"
SDDM_THEME_REPO="${RETRO_SDDM_THEME:-https://github.com/JaKooLit/simple-sddm-2.git}"
SRC="$HOME/.local/share/retro-orbit"
CFG="${XDG_CONFIG_HOME:-$HOME/.config}"
RETRO_DIR="$CFG/retro-orbit"
THEME=""; YES=0; EXTRAS=1; SKIP_HYPR=0; REASK=0; PICKS=""
for a in "$@"; do
  case "$a" in
    --picks=*) PICKS="${a#--picks=}" ;;   # answers from installer.sh: one key=1|0 per line
    --yes|-y) YES=1 ;;
    --no-extras) EXTRAS=0 ;;
    --skip-hyprland) SKIP_HYPR=1 ;;
    --reask) REASK=1 ;;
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
# pick <key> → 0 if installer.sh's answers say key=1, 1 if key=0, 2 if not answered
pick() { [ -n "$PICKS" ] && [ -f "$PICKS" ] || return 2
  grep -qx "$1=1" "$PICKS" && return 0; grep -qx "$1=0" "$PICKS" && return 1; return 2; }
ask() {  # ask [key] "question" default(y/n) → 0 for yes; a key answered in --picks skips the question
  local key=""; [ $# -ge 3 ] && { key="$1"; shift; }
  local q="$1" def="${2:-y}" ans hint="[Y/n]" r=2
  [ "$def" = n ] && hint="[y/N]"
  if [ -n "$key" ]; then pick "$key" && r=0 || r=$?; fi
  [ "$r" = 0 ] && { say "$q yes"; return 0; }
  [ "$r" = 1 ] && { say "$q no"; return 1; }
  [ "$YES" = 1 ] && { say "$q $hint y"; return 0; }
  [ -z "$TTY" ] && return 1          # no keyboard: skip extras (they're listed at the end)
  printf '%s %s %s ' "$(c '??')" "$q" "$hint"; read -r ans <"$TTY" || ans=""
  ans="${ans:-$def}"; [[ "$ans" =~ ^[Yy] ]]
}
offered() {  # offered <name> — remember a question was answered (only when it really was asked)
  [ -n "$TTY" ] || [ "$YES" = 1 ] || return 0
  touch "$RETRO_DIR/.$1-offered"
}
prebuilt() {  # prebuilt <pkg>: our release build (prebuilt.list: file + sha256) instead of compiling it; 1 if not done
  local line file sum tmp ok=1
  line="$(grep -E "^$1[[:space:]]*\|" "$SRC/prebuilt.list" 2>/dev/null | head -n1)"; [ -n "$line" ] || return 1
  file="$(echo "$line" | cut -d'|' -f2 | tr -d ' ')"; sum="$(echo "$line" | cut -d'|' -f3 | tr -d ' ')"
  tmp="$(mktemp -d)"
  if curl -fsSL --max-time 60 -o "$tmp/$file" "https://github.com/DamienR1/retro-orbit/releases/download/prebuilt/$file" \
     && echo "$sum  $tmp/$file" | sha256sum -c --quiet - \
     && sudo pacman -U --needed --noconfirm "$tmp/$file" >/dev/null; then ok=0; fi
  rm -rf "$tmp"; return $ok
}
aur() {  # aur <pkg…> — install from the AUR with yay or paru (step 1 installs yay if neither is there)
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

# ------------------------------------------------------------------ 1. Hyprland + packages
PKGS=(
  # compositor and session
  hyprland hyprlock hypridle hyprpolkitagent hyprsunset xdg-desktop-portal-hyprland xdg-desktop-portal-gtk
  qt5-wayland qt6-wayland qt5ct qt6ct sddm qt6-svg qt6-declarative qt6-5compat qt6-virtualkeyboard qt6-multimedia-ffmpeg
  # bar, menus, notifications, wallpaper, terminal, files
  waybar rofi swaync awww kitty thunar thunar-volman tumbler gvfs xdg-user-dirs
  # control center (Arch icon on the bar) and workspace overview; the desktop widgets use it too
  quickshell
  # screenshots, clipboard, media keys, audio, network, bluetooth
  grim slurp wl-clipboard cliphist brightnessctl playerctl pavucontrol
  pipewire wireplumber pipewire-pulse networkmanager network-manager-applet bluez bluez-utils blueman
  # theme engine, fonts, icons, shell
  python python-gobject librsvg ffmpeg libnotify jq imagemagick
  ttf-jetbrains-mono-nerd noto-fonts noto-fonts-emoji papirus-icon-theme adw-gtk-theme nwg-look nwg-displays
  zsh starship fastfetch
  # opened by bar modules: audio visualizer, CPU / memory and GPU monitors
  cava btop nvtop
  # text from the screen (OCR), screen recording
  tesseract tesseract-data-eng wf-recorder
)
if [ "$SKIP_HYPR" = 0 ]; then
  head_ "Step 1 of 3 — Hyprland and packages"
  command -v Hyprland >/dev/null 2>&1 || FRESH_HYPR=1
  say "Installing ${#PKGS[@]} packages from the Arch repos (asks for your password)…"
  sudo pacman -Syu --needed --noconfirm base-devel git "${PKGS[@]}"
  # NVIDIA: the open kernel driver (DKMS, so every installed kernel gets it) and Hyprland's settings for it
  GPU=""; for v in /sys/bus/pci/devices/*/vendor; do [ "$(cat "$v")" = 0x10de ] && case "$(cat "${v%vendor}class")" in 0x03*) GPU=nvidia ;; esac; done
  if [ "$GPU" = nvidia ] && ask nvidia "NVIDIA GPU found: install its driver (nvidia-open) for Hyprland?" y; then
    heads=(); for k in /usr/lib/modules/*/pkgbase; do [ -f "$k" ] && heads+=("$(cat "$k")-headers"); done
    sudo pacman -S --needed --noconfirm nvidia-open-dkms nvidia-utils egl-wayland libva-nvidia-driver "${heads[@]}" \
      || warn "NVIDIA driver install failed — retry: sudo pacman -S nvidia-open-dkms nvidia-utils ${heads[*]}"
    say "NVIDIA: Hyprland picks its settings when the driver is loaded (after the reboot)"
  fi
  # AUR helper, then the one AUR package the rice needs (the logout menu)
  if ! command -v yay >/dev/null 2>&1 && ! command -v paru >/dev/null 2>&1; then
    say "Installing yay (AUR helper)…"
    tmp="$(mktemp -d)"; git clone --depth 1 https://aur.archlinux.org/yay-bin.git "$tmp/yay-bin"
    ( cd "$tmp/yay-bin" && makepkg -si --noconfirm ) || warn "yay install failed — install wlogout by hand later"
    rm -rf "$tmp"
  fi
  # with installer picks, wlogout joins the one AUR batch in step 2 (fewer AUR runs)
  [ -n "$PICKS" ] || command -v wlogout >/dev/null 2>&1 || prebuilt wlogout || aur wlogout || warn "wlogout install failed — CTRL+ALT+P (logout menu) won't open"
  # SDDM login screen theme that Retro Orbit restyles (retro-theme --login)
  if [ ! -f /usr/share/sddm/themes/simple_sddm_2/theme.conf ]; then
    tmp="$(mktemp -d)"
    if git clone --depth 1 "$SDDM_THEME_REPO" "$tmp/simple_sddm_2"; then
      rm -rf "$tmp/simple_sddm_2/.git"; sudo cp -r "$tmp/simple_sddm_2" /usr/share/sddm/themes/
    else warn "Couldn't download the SDDM theme — the login screen keeps the default look"; fi
    rm -rf "$tmp"
  fi
  if [ -d /usr/share/sddm/themes/simple_sddm_2 ] && ! grep -rqs '^Current=simple_sddm_2' /etc/sddm.conf /etc/sddm.conf.d; then
    sudo mkdir -p /etc/sddm.conf.d
    printf '[Theme]\nCurrent=simple_sddm_2\n' | sudo tee /etc/sddm.conf.d/10-retro-orbit.conf >/dev/null
  fi
  # login manager, network, bluetooth; zsh as your shell
  systemctl is-enabled --quiet sddm 2>/dev/null || systemctl list-unit-files --type=service --state=enabled 2>/dev/null \
    | grep -qE '^(gdm|lightdm|ly|greetd)\.service' || sudo systemctl enable sddm.service
  sudo systemctl enable --now NetworkManager.service bluetooth.service >/dev/null 2>&1 || true
  xdg-user-dirs-update 2>/dev/null || true
  [ "$(getent passwd "$USER" | cut -d: -f7)" = /usr/bin/zsh ] || sudo chsh -s /usr/bin/zsh "$USER" || true
fi

# ------------------------------------------------------------------ 2. Retro Orbit
head_ "Step 2 of 3 — Retro Orbit"
if [ -d "$SRC/.git" ]; then
  say "Updating Retro Orbit…"
  if ! git -C "$SRC" pull --ff-only; then
    # local edits or rewritten history: start from a fresh copy (the old one is kept aside)
    warn "Couldn't update the downloaded copy — downloading a fresh one (old copy: $SRC.old)"
    rm -rf "$SRC.old"; mv "$SRC" "$SRC.old"; git clone --depth 1 "$REPO" "$SRC"
  fi
else
  say "Downloading Retro Orbit…"; mkdir -p "$(dirname "$SRC")"; git clone --depth 1 "$REPO" "$SRC"
fi
# Small things the theme engine uses (all in the official repos)

[ -z "$THEME" ] && [ -f "$RETRO_DIR/current" ] && THEME="$(cat "$RETRO_DIR/current")"
if [ -z "$THEME" ]; then
  say "Themes: orbit (navy+orange) · expedition (blue+sunset) · red-planet · nebula (purple) · aurora (green) · earthrise (ocean+land) · solar (yellow) · stardust (pink) · eclipse (black+white)"
  if [ -n "$TTY" ] && [ "$YES" = 0 ]; then
    printf '%s Which theme to start with? [orbit] ' "$(c '??')"; read -r THEME <"$TTY" || THEME=""
  fi
  THEME="${THEME:-orbit}"
fi
( cd "$SRC" && RETRO_FROM_SETUP=1 bash ./install.sh "$THEME" )
RT="$RETRO_DIR/retro-theme.sh"
pk() { pick "$1" && echo 0 || echo $?; }   # pick's answer as text, safe under set -e
# Desktop choices from installer.sh (install.sh's defaults: solid windows, docking animations, 24-hour clock)
if [ -n "$PICKS" ]; then
  LAYOUT="$(sed -n 's/^layout=//p' "$PICKS")"; [ -n "$LAYOUT" ] && { "$RT" --layout "$LAYOUT" >/dev/null 2>&1 || warn "Bar layout $LAYOUT not applied"; }
  [ "$(pk solid)" = 1 ] && { "$RT" --opacity default || warn "retro-theme --opacity default failed"; }
  [ "$(pk anim)" = 1 ] && { "$RT" --restore-animations || warn "retro-theme --restore-animations failed"; }
  [ "$(pk clock24)" = 1 ] && { "$RT" --clock 12 || warn "retro-theme --clock 12 failed"; }
  [ "$(pk autohide)" = 0 ] && { "$RT" --autohide on || warn "retro-theme --autohide on failed"; }
  [ "$(pk sounds)" = 1 ] && { "$RT" --sounds off || warn "retro-theme --sounds off failed"; }
  [ "$(pk fuel)" = 1 ] && { "$RT" --fuel off || warn "retro-theme --fuel off failed"; }
fi
# Step 1 installed SDDM and its theme, so the login screen is part of the base install
[ -f "$RETRO_DIR/.login-enabled" ] || ! ask login "Theme the login screen (SDDM)?" y || "$RT" --login <"${TTY:-/dev/null}" || warn "Login screen step failed — retry: retro-theme --login"

# Apps and AI tools picked in installer.sh (apps.list / ai.list: key | label | repo pkgs | AUR pkgs | default | services)
if [ -n "$PICKS" ] && [ -f "$SRC/apps.list" ]; then
  KEYS=()
  while IFS='|' read -r list key _; do
    key="$(echo $key)"; case "$key" in ''|'#'*) continue ;; esac
    [ "$(pk "${list}_$key")" = 0 ] || continue
    KEYS+=("$key")
  done < <(for list in app ai; do f="$SRC/apps.list"; [ $list = ai ] && f="$SRC/ai.list"
            [ -f "$f" ] && sed "s/^/$list|/" "$f"; done)
  # The extras' packages go in the same batch: one pacman and one AUR run instead of one per extra.
  # (Each pacman run repeats its hooks — initramfs rebuilds, icon caches — so fewer runs is faster.)
  # The extras below still install their own package if this batch missed it.
  xr=(); xa=()
  command -v wlogout >/dev/null 2>&1 || prebuilt wlogout || xa+=(wlogout)
  { [ "$(pk splash)" = 0 ] || [ "$(pk logo)" = 0 ]; } && xr+=(plymouth)
  [ "$(pk snapshots)" = 0 ] && [ "$(findmnt -no FSTYPE / 2>/dev/null)" = btrfs ] && xr+=(snapper snap-pac grub-btrfs inotify-tools)
  [ "$(pk live)" = 0 ] && ! command -v mpvpaper >/dev/null 2>&1 && ! prebuilt mpvpaper && xa+=(mpvpaper)
  [ "$(pk spotify)" = 0 ] && ! command -v spotify >/dev/null 2>&1 && xa+=(spotify)
  [ "$(pk vencord)" = 0 ] && xa+=(vesktop-bin)
  [ "$(pk pokefetch)" = 0 ] && xa+=(pokemon-colorscripts-git)
  [ "$(pk fonts)" = 0 ] && xr+=(ttf-firacode-nerd ttf-iosevka-nerd ttf-hack-nerd ttf-cascadia-mono-nerd ttf-ibmplex-mono-nerd ttf-victor-mono-nerd ttf-meslo-nerd ttf-sourcecodepro-nerd)
  # power-profiles-daemon conflicts with tlp / tuned-ppd: a conflict would stop the whole batch, so skip it then
  [ "$(pk power)" != 1 ] && ! pacman -Qq tlp >/dev/null 2>&1 && ! pacman -Qq tuned-ppd >/dev/null 2>&1 && xr+=(power-profiles-daemon)
  # Spicetify downloads while the packages install (it only writes to ~/.spicetify)
  SPICE_PID=""
  if [ "$(pk spotify)" = 0 ] && [ ! -x "$HOME/.spicetify/spicetify" ]; then
    ( st="$(mktemp)"; curl -fsSL https://raw.githubusercontent.com/spicetify/cli/main/install.sh -o "$st" \
        && setsid -w sh "$st" </dev/null >/dev/null 2>&1; rm -f "$st" ) &
    SPICE_PID=$!
  fi
  if [ ${#KEYS[@]} -gt 0 ] || [ ${#xr[@]} -gt 0 ] || [ ${#xa[@]} -gt 0 ]; then
    head_ "Apps, AI tools and extras you picked"
    RETRO_EXTRA_REPO="${xr[*]}" RETRO_EXTRA_AUR="${xa[*]}" RETRO_SRC="$SRC" bash "$SRC/bin/apps.sh" install "${KEYS[@]}" <"${TTY:-/dev/null}" \
      || warn "Some apps didn't install — retry: retro-orbit app install ${KEYS[*]}"
  fi
fi
command -v wlogout >/dev/null 2>&1 || aur wlogout || warn "wlogout install failed — CTRL+ALT+P (logout menu) won't open"

# Personal picks from installer.sh: wallpaper folder, theme previews, colors from wallpaper, browsers, power profiles,
# and the first-run location / calendar for the widget cards. Default on: only a "no" in the picks skips one.
if :; then
  if [ "$(pk wallpapers)" != 1 ]; then
    mkdir -p "$HOME/Wallpapers"
    bm="$CFG/gtk-3.0/bookmarks"; mkdir -p "$CFG/gtk-3.0"   # a Thunar / file-dialog sidebar entry
    grep -qs "file://$HOME/Wallpapers" "$bm" || echo "file://$HOME/Wallpapers Wallpapers" >> "$bm"
    say "Wallpapers: drop images in ~/Wallpapers, pick them with SUPER+SPACE → Appearance → Wallpaper"
  fi
  [ "$(pk previews)" != 1 ] && "$RT" --previews on >/dev/null
  [ "$(pk wallcolors)" != 1 ] && touch "$RETRO_DIR/.wallcolors"
  # (no picks file: the batch above didn't run, so install it here; skipped next to tlp / tuned-ppd, which conflict)
  [ "$(pk power)" != 1 ] && ! pacman -Qq power-profiles-daemon tlp tuned-ppd >/dev/null 2>&1 \
    && [ -z "$(pacman -Qq tlp tuned-ppd 2>/dev/null)" ] && sudo pacman -S --needed --noconfirm power-profiles-daemon >/dev/null 2>&1
  if [ "$(pk power)" != 1 ] && pacman -Qq power-profiles-daemon >/dev/null 2>&1; then
    sudo systemctl enable --now power-profiles-daemon.service >/dev/null 2>&1 && say "Power profiles on (bar button, control center)"
  fi
  if [ "$(pk browsers)" != 1 ] && { command -v brave >/dev/null 2>&1 || command -v chromium >/dev/null 2>&1 || command -v google-chrome-stable >/dev/null 2>&1; }; then
    "$RT" --browsers >/dev/null || warn "Browser colors not set — retry: retro-theme --browsers"
  fi
  city=""; cal=""; [ -n "$PICKS" ] && { city="$(sed -n 's/^city=//p' "$PICKS")"; cal="$(sed -n 's/^calendar=//p' "$PICKS")"; }
  if [ -n "$city" ]; then
    "$RETRO_DIR/bin/widget-setup.sh" location "$city" >/dev/null 2>&1 \
      && say "Weather and ISS location: $(head -n1 "$CFG/waybar-weather/cityname.txt" 2>/dev/null)" \
      || warn "Location \"$city\" not set — retry: SUPER+SPACE → Setup → Location"
  fi
  if [ -n "$cal" ]; then
    "$RETRO_DIR/bin/widget-setup.sh" calendar "$cal" >/dev/null 2>&1 && say "Calendar linked" \
      || warn "Calendar link not saved — retry: SUPER+SPACE → Setup → Calendar link"
    sed -i '/^calendar=/d' "$PICKS"   # the private link stays only in calendar.url
  fi
fi

# ------------------------------------------------------------------ 3. extras
if [ "$EXTRAS" = 1 ]; then
  head_ "Step 3 of 3 — optional extras"
  if [ "$REASK" = 1 ]; then
    # ask again about every extra you haven't turned on (ones that are on stay on)
    rm -f "$RETRO_DIR"/.*-offered
    say "Asking about every optional extra again."
  fi
  asked=0
  if [ ! -f "$RETRO_DIR/.apps-enabled" ]; then asked=1
    ask apps "Make GTK/Qt apps (Thunar, settings, …) use the theme colors? (asks for your password)" y && { "$RT" --apps <"${TTY:-/dev/null}" || warn "Apps step failed — retry: retro-theme --apps"; }
  fi
  if [ ! -f "$RETRO_DIR/.boot-enabled" ] && [ ! -f "$RETRO_DIR/.boot-offered" ]; then asked=1
    offered boot
    BOOT_PARTS=""
    if [ -d /boot/grub ] || command -v grub-mkconfig >/dev/null 2>&1; then
      ask grub "Boot menu: theme the GRUB menu where you pick Linux or Windows?" y && BOOT_PARTS+="grub,"
    fi
    if [ -f /etc/mkinitcpio.conf ]; then
      ask splash "Boot splash: a Retro Orbit animation while Linux starts (Plymouth)?" y && BOOT_PARTS+="splash,"
      if grep -Eqs '^[^#]*--splash' /etc/mkinitcpio.d/*.preset; then
        ask logo "Boot logo: your mission badge instead of the Arch logo at the very start?" y && BOOT_PARTS+="logo,"
      fi
    fi
    if [ -n "$BOOT_PARTS" ]; then
      say "Boot pieces: ${BOOT_PARTS%,} (asks for your password, ~1 min)"
      "$RT" --boot "${BOOT_PARTS%,}" <"${TTY:-/dev/null}" || warn "Boot step failed — retry: retro-theme --boot ${BOOT_PARTS%,}"
    else
      say "Boot screens: left as they are."
    fi
  fi
  # boot screens still show the old MK2 / MK3 badge: refresh them to ORBIT
  if [ -f "$RETRO_DIR/.boot-enabled" ] && \
     [ "$(cat "$RETRO_DIR/.boot-badge" 2>/dev/null)" != orbit ]; then asked=1
    ask "Update your boot screens to the ORBIT badge? (asks for your password, ~1 min)" y && { "$RT" --boot <"${TTY:-/dev/null}" || warn "Boot step failed — retry: retro-theme --boot"; }
  fi
  if [ ! -f "$RETRO_DIR/.live-enabled" ] && [ ! -f "$RETRO_DIR/.live-offered" ]; then asked=1
    offered live
    if ls /sys/class/power_supply/*/type 2>/dev/null | xargs -r cat | grep -q Battery; then
      STARS_Q="Drifting stars behind the stripes? (plays only on the charger; installs mpvpaper)"
    else
      STARS_Q="Drifting stars behind the stripes? (this PC has no battery, so they play all the time; installs mpvpaper)"
    fi
    if ask live "$STARS_Q" n; then
      command -v mpvpaper >/dev/null 2>&1 || prebuilt mpvpaper || aur mpvpaper || true
      "$RT" --live on || true
    fi
  fi
  if [ ! -f "$RETRO_DIR/.spotify-enabled" ] && [ ! -f "$RETRO_DIR/.spotify-offered" ]; then asked=1
    offered spotify
    if ask spotify "Install Spotify with the Retro Orbit theme (Spicetify)?" n; then
      # the AUR spotify package ships the app itself (spotify-launcher only downloads it on its first run),
      # so Spicetify can patch it right now
      command -v spotify >/dev/null 2>&1 || [ -d /opt/spotify ] || aur spotify || warn "Spotify install failed — retry: yay -S spotify"
      # official installer into ~/.spicetify (prebuilt; the AUR package compiles). Without a terminal it skips its
      # Marketplace question and exits 1 even though spicetify installed, so check for the program instead
      [ -n "${SPICE_PID:-}" ] && wait "$SPICE_PID" 2>/dev/null || true   # started in step 2, beside the package batch
      if ! command -v spicetify >/dev/null 2>&1 && [ ! -x "$HOME/.spicetify/spicetify" ]; then
        st="$(mktemp)"   # a file, not a pipe: with pipefail a failed pipe would end setup
        curl -fsSL https://raw.githubusercontent.com/spicetify/cli/main/install.sh -o "$st" \
          && { setsid -w sh "$st" </dev/null >/dev/null 2>&1 || true; }   # -w: wait; setsid: no terminal for its prompt
        rm -f "$st"
        [ -x "$HOME/.spicetify/spicetify" ] || warn "Spicetify install failed — retry: curl -fsSL https://raw.githubusercontent.com/spicetify/cli/main/install.sh | sh"
      fi
      export PATH="$HOME/.spicetify:$PATH"
      mkdir -p "$HOME/.config/spotify"; [ -f "$HOME/.config/spotify/prefs" ] || : > "$HOME/.config/spotify/prefs"   # Spotify writes it on its first run; Spicetify only needs it to exist
      if "$RT" --spotify; then say "Spotify is themed (Spicetify)."
      else "$RETRO_DIR/bin/app-mods.sh" want spotify; say "Spotify: open it once and close it; Retro Orbit themes it then (by itself)."; fi
    fi
  fi
  STEAM_HOME=""
  for d in "$HOME/.local/share/Steam" "$HOME/.steam/steam"; do [ -d "$d/steamui" ] && STEAM_HOME="$d" && break; done
  if { [ -n "$STEAM_HOME" ] || command -v steam >/dev/null 2>&1; } && [ ! -f "$RETRO_DIR/.steam-enabled" ] && [ ! -f "$RETRO_DIR/.steam-offered" ]; then asked=1
    offered steam
    if [ -d /usr/lib/millennium ]; then
      if ask steam "Theme Steam with Retro Orbit (Millennium is installed)?" y; then
        # Steam unpacks its UI on the first run: theme it now if that happened, else right after it (bin/app-mods.sh)
        if [ -n "$STEAM_HOME" ]; then "$RT" --steam || warn "Steam step failed — retry: retro-theme --steam"
        else "$RETRO_DIR/bin/app-mods.sh" want steam; say "Steam: open it once and close it; Retro Orbit themes it then (by itself)."; fi
      fi
    elif ask steam "Theme Steam with Retro Orbit? (installs Millennium, the Steam theme loader; asks for your password)" n; then
      if "$RT" --millennium; then   # upstream release: the AUR packages miss Steam's 64-bit loader or compile ~20 min
        if [ -n "$STEAM_HOME" ]; then "$RT" --steam || warn "Steam step failed — retry: retro-theme --steam"
        else "$RETRO_DIR/bin/app-mods.sh" want steam; say "Steam: open it once and close it; Retro Orbit themes it then (by itself)."; fi
      else
        warn "Millennium install failed — retry: retro-theme --millennium, then: retro-theme --steam"
      fi
    fi
  fi
  # Vencord: Vesktop is Discord with Vencord built in, so the theme is on from its first start.
  # The official Discord app (if installed) gets Vencord patched in after its first run (bin/app-mods.sh).
  if [ ! -f "$RETRO_DIR/.vencord-offered" ]; then asked=1
    offered vencord
    if ask vencord "Discord with Vencord and the Retro Orbit theme? (installs Vesktop)" n; then
      if command -v vesktop >/dev/null 2>&1 || aur vesktop-bin; then
        mkdir -p "$HOME/.config/vesktop/settings"   # Vesktop's settings folder: the theme is switched on before its first start
        "$RT" --discord >/dev/null && say "Vesktop (Discord + Vencord) installed and themed."
      else
        warn "Vesktop install failed — retry: yay -S vesktop-bin, then: retro-theme --discord"
      fi
      command -v discord >/dev/null 2>&1 && "$RETRO_DIR/bin/app-mods.sh" want discord
    fi
  fi
  # Obsidian: the theme snippet goes into each vault; the first vault exists after Obsidian's first start
  if command -v obsidian >/dev/null 2>&1 && [ ! -f "$RETRO_DIR/.obsidian-offered" ]; then asked=1
    offered obsidian
    if ask obsidian "Theme Obsidian with Retro Orbit? (every vault, follows theme switches)" y; then
      "$RETRO_DIR/bin/app-mods.sh" want obsidian
      say "Obsidian: open (or create) a vault once; Retro Orbit themes it then (by itself)."
    fi
  fi
  # starship: the shell prompt in the theme's colors (install.sh already hooked it into ~/.zshrc)
  if ! command -v starship >/dev/null 2>&1 && [ ! -f "$RETRO_DIR/.starship-offered" ]; then asked=1
    offered starship
    if ask starship "Starship shell prompt in the theme's colors? (open a new terminal afterwards)" y; then
      if sudo pacman -S --needed --noconfirm starship; then
        "$RT" --reapply >/dev/null 2>&1 || true   # writes ~/.config/starship.toml
        say "Starship installed: open a new terminal to see the prompt."
      else
        warn "Starship install failed — retry: sudo pacman -S starship, then retro-theme --reapply"
      fi
    fi
  fi
  # desktop widgets: Quickshell cards on the main monitor while its workspace is empty
  if [ ! -f "$RETRO_DIR/.widgets-on" ] && [ ! -f "$RETRO_DIR/.widgets-offered" ]; then asked=1
    offered widgets
    if ask widgets "Desktop widgets (clock, weather, calendar, telemetry… on empty workspaces; installs quickshell)?" y; then
      if sudo pacman -S --needed --noconfirm quickshell python; then
        "$RT" --widgets on || warn "Widgets didn't start — retry: retro-theme --widgets on"
        say "Widgets: show them on an empty workspace; pick cards with  retro-theme --widgets"
      else
        warn "quickshell install failed — retry: sudo pacman -S quickshell, then retro-theme --widgets on"
      fi
    fi
  fi
  # orbit-fetch: pixel planet + system info when a terminal opens (github.com/DamienR1/orbit-fetch)
  ORBIT_FETCH_URL="https://raw.githubusercontent.com/DamienR1/orbit-fetch/main/setup.sh"
  if [ -x "$HOME/.local/bin/orbit-fetch" ]; then
    # already installed: keep it up to date along with Retro Orbit
    curl -fsSL "$ORBIT_FETCH_URL" | bash >/dev/null 2>&1 && say "orbit-fetch: up to date" || warn "orbit-fetch update failed — retry: curl -fsSL $ORBIT_FETCH_URL | bash"
  elif [ ! -f "$RETRO_DIR/.orbit-fetch-offered" ]; then asked=1
    offered orbit-fetch
    if ask fetch "Install orbit-fetch (a pixel planet and system info when you open a terminal)?" y; then
      command -v fastfetch >/dev/null 2>&1 || sudo pacman -S --needed --noconfirm fastfetch || true
      if curl -fsSL "$ORBIT_FETCH_URL" | bash; then
        say "orbit-fetch installed: open a new terminal to see a planet."
      else
        warn "orbit-fetch install failed — retry: curl -fsSL $ORBIT_FETCH_URL | bash"
      fi
    fi
  fi
  # pokéfetch: a random Pokémon next to fastfetch's system info when a terminal opens (instead of orbit-fetch)
  if ! grep -q 'retro-orbit: pokefetch' "$HOME/.zshrc" 2>/dev/null && [ ! -f "$RETRO_DIR/.pokefetch-offered" ]; then asked=1
    offered pokefetch
    if ask pokefetch "Show a random Pokémon and system info when a terminal opens (pokéfetch)?" n; then
      if command -v pokemon-colorscripts >/dev/null 2>&1 || aur pokemon-colorscripts-git; then
        printf '\n[[ $- == *i* ]] && command -v pokemon-colorscripts >/dev/null && pokemon-colorscripts --no-title -s -r | fastfetch --logo-type file-raw --logo-height 10 --logo-width 5 --logo -   # retro-orbit: pokefetch\n' >> "$HOME/.zshrc"
        say "pokéfetch on: open a new terminal to see a Pokémon."
      else
        warn "pokemon-colorscripts didn't install — retry: yay -S pokemon-colorscripts-git"
      fi
    fi
  fi
  # last: once snapper is set up, every package install takes two snapshots (and grub-btrfs rebuilds GRUB)
  if [ ! -f "$RETRO_DIR/.snapshots-enabled" ] && [ ! -f "$RETRO_DIR/.snapshots-offered" ] && \
     [ "$(findmnt -no FSTYPE / 2>/dev/null)" = btrfs ] && command -v grub-mkconfig >/dev/null 2>&1; then asked=1
    offered snapshots
    ask snapshots "System snapshots: save the system before every update, so you can boot the old one from GRUB if it breaks? (asks for your password)" y \
      && { "$RT" --snapshots <"${TTY:-/dev/null}" || warn "Snapshots step failed — retry: retro-theme --snapshots"; }
  fi
  [ "$asked" = 0 ] && say "All extras are already set up."
fi

# ------------------------------------------------------------------ done
head_ "Done — liftoff"
pending=""
[ -f "$RETRO_DIR/.login-enabled" ] || pending+=" --login"
[ -f "$RETRO_DIR/.apps-enabled" ]  || pending+=" --apps"
[ -f "$RETRO_DIR/.boot-enabled" ] || [ -f "$RETRO_DIR/.boot-offered" ] || pending+=" --boot"
[ -n "$pending" ] && say "Not set up yet (optional): $(for p in $pending; do printf 'retro-theme %s   ' "$p"; done)"
say "Switch themes: the ◐ button at the right end of the top bar, or  retro-theme <name>"
say "Discord (with Vencord or Vesktop) picks up the theme by itself — see the README if it doesn't."
say "Every command:  retro-theme --help   ·   Guide: https://github.com/DamienR1/retro-orbit"
if [ "${FRESH_HYPR:-0}" = 1 ]; then
  say "Hyprland was just installed: reboot now, log in on the Retro Orbit login screen, and enjoy."
else
  say "Open a new terminal so the  retro-theme  command is found."
fi
