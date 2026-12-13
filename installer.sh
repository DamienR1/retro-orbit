#!/usr/bin/env bash
# Retro Orbit installer: pick a theme, design, bar and extras with checkboxes, then run setup.sh.
# Works on a bare TTY (fresh Arch install, before Hyprland exists), over SSH, or in a terminal.
#   bash installer.sh            → the menus, then the install
#   bash installer.sh --dry-run  → the menus, then print the answers instead of installing
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
RAW="https://raw.githubusercontent.com/DamienR1/retro-orbit/main"
SETUP_URL="$RAW/setup.sh"
CFG="${XDG_CONFIG_HOME:-$HOME/.config}"
RETRO_DIR="$CFG/retro-orbit"
DRY=0; [ "${1:-}" = "--dry-run" ] && DRY=1

[ "$(id -u)" -ne 0 ] || { echo "Run this as your normal user (not root / sudo). It asks for your password when needed."; exit 1; }
command -v pacman >/dev/null 2>&1 || { echo "Retro Orbit installs on Arch Linux (pacman not found)."; exit 1; }
if ! command -v dialog >/dev/null 2>&1; then
  echo ":: The installer menus need 'dialog' (one small package)."
  sudo pacman -S --needed --noconfirm dialog
fi

# Dark neutral: white on black, orange (#E8742C) titles and highlights. The terminal's red slots are
# recolored to that orange while the installer runs and put back when it exits.
orange_on()  { if [ "${TERM:-}" = linux ]; then printf '\033]P1E8742C\033]P9E8742C'; else printf '\033]4;1;#E8742C\007\033]4;9;#E8742C\007'; fi; }
orange_off() { if [ "${TERM:-}" = linux ]; then printf '\033]R'; else printf '\033]104;1;9\007'; fi; }
orange_on
RC="$(mktemp)"; trap 'rm -f "$RC"; orange_off' EXIT
cat > "$RC" <<'EOF'
use_shadow = OFF
use_colors = ON
screen_color = (WHITE,BLACK,OFF)
dialog_color = (WHITE,BLACK,OFF)
title_color = (RED,BLACK,ON)
border_color = (WHITE,BLACK,OFF)
border2_color = (WHITE,BLACK,OFF)
button_active_color = (BLACK,RED,OFF)
button_inactive_color = (WHITE,BLACK,OFF)
button_key_active_color = (BLACK,RED,OFF)
button_key_inactive_color = (RED,BLACK,ON)
button_label_active_color = (BLACK,RED,OFF)
button_label_inactive_color = (WHITE,BLACK,ON)
menubox_color = (WHITE,BLACK,OFF)
menubox_border_color = (WHITE,BLACK,OFF)
menubox_border2_color = (WHITE,BLACK,OFF)
item_color = (WHITE,BLACK,OFF)
item_selected_color = (BLACK,RED,OFF)
tag_color = (RED,BLACK,ON)
tag_selected_color = (BLACK,RED,OFF)
tag_key_color = (RED,BLACK,ON)
tag_key_selected_color = (BLACK,RED,OFF)
check_color = (RED,BLACK,ON)
check_selected_color = (BLACK,RED,OFF)
inputbox_color = (WHITE,BLACK,OFF)
inputbox_border_color = (WHITE,BLACK,OFF)
uarrow_color = (RED,BLACK,ON)
darrow_color = (RED,BLACK,ON)
itemhelp_color = (WHITE,BLACK,OFF)
EOF
export DIALOGRC="$RC"

STEPS=(pre-flight theme design desktop system apps ai extras personal install)
step_title() { printf 'RETRO ORBIT ── installer ── step %s/%s: %s' "$(( $1 + 1 ))" "${#STEPS[@]}" "${STEPS[$1]}"; }
# d <step> <dialog args…> → the choice on stdout; returns dialog's status (0 next, 1 back, 255 esc)
d() { local s="$1"; shift
  dialog --colors --backtitle "$(step_title "$s")" --ok-label "Next" --cancel-label "Back" "$@" 3>&1 1>&2 2>&3 3>&-; }
on() { [ "${PICK[$1]}" = 1 ] && echo on || echo off; }
declare -A LABEL=([widgets]="widgets" [live]="animated wallpaper" [anim]="animations" [solid]="solid windows" [autohide]="auto-hide bar"
  [clock24]="24-hour clock" [sounds]="UI sounds" [fuel]="battery alerts" [login]="login screen" [apps]="GTK/Qt apps" [grub]="GRUB menu"
  [splash]="boot splash" [logo]="boot logo" [nvidia]="NVIDIA driver" [snapshots]="snapshots" [starship]="starship" [fetch]="orbit-fetch" [pokefetch]="pokéfetch" [spotify]="Spotify + Spicetify" [vencord]="Vesktop + Vencord" [obsidian]="Obsidian theme" [steam]="Millennium"
  [wallpapers]="wallpaper picker" [previews]="theme previews" [wallcolors]="colors from wallpaper" [fonts]="extra fonts" [browsers]="browser colors" [power]="power profiles")

# ---- pre-flight: what this PC has decides which options make sense
NET="no"; curl -fsI --max-time 5 https://archlinux.org >/dev/null 2>&1 && NET="yes"
FREE="$(df -h --output=avail "$HOME" | tail -1 | tr -d ' ')"
FS="$(findmnt -no FSTYPE / 2>/dev/null || echo ?)"
GRUB="no"; { [ -d /boot/grub ] || command -v grub-mkconfig >/dev/null 2>&1; } && GRUB="yes"
GPU=""; for v in /sys/bus/pci/devices/*/vendor; do [ "$(cat "$v")" = 0x10de ] && case "$(cat "${v%vendor}class")" in 0x03*) GPU=nvidia ;; esac; done
BAT="no"; ls /sys/class/power_supply/*/type 2>/dev/null | xargs -r cat | grep -q Battery && BAT="yes"
HYPR="not yet (setup installs it)"; command -v Hyprland >/dev/null 2>&1 && HYPR="$(Hyprland --version 2>/dev/null | head -1 | cut -c1-40)"
# disk encryption: LUKS under / (dm-crypt). It can only be set up when Arch is installed (archinstall: Disk encryption)
LUKS="no"; [ "$(lsblk -no TYPE "$(findmnt -no SOURCE / 2>/dev/null | sed 's/\[.*//')" -s 2>/dev/null | grep -c crypt)" -gt 0 ] && LUKS="yes"
SNAP_OK=0; [ "$FS" = btrfs ] && [ "$GRUB" = yes ] && SNAP_OK=1

declare -A PICK=(
  [widgets]=1 [live]=0 [anim]=1 [solid]=1 [autohide]=0 [clock24]=1 [sounds]=1 [fuel]="$([ "$BAT" = yes ] && echo 1 || echo 0)"
  [login]=1 [apps]=1 [grub]="$([ "$GRUB" = yes ] && echo 1 || echo 0)" [splash]=1 [logo]=0 [snapshots]="$SNAP_OK" [nvidia]="$([ "$GPU" = nvidia ] && echo 1 || echo 0)"
  [starship]=1 [fetch]=1 [pokefetch]=0 [spotify]=0 [vencord]=0 [obsidian]=1 [steam]=0
  [wallpapers]=1 [previews]=1 [wallcolors]=1 [fonts]=0 [browsers]=1 [power]=1
)
CITY=""; CAL=""   # first-run setup for the weather / ISS cards and the calendar card (both optional)
THEME=orbit; DESIGN=retro; LAYOUT=btop; FETCH=orbit
# catalogs from the repo (apps.list, ai.list): key | label | repo pkgs | AUR pkgs | default | services
load_list() {  # load_list <file> <prefix> → keys on stdout; fills PICK / LABEL
  local f="$HERE/$1" key label def
  [ -f "$f" ] || { f="$(mktemp)"; curl -fsSL "$RAW/$1" -o "$f" || : > "$f"; }
  while IFS='|' read -r key label _ _ def _; do
    key="$(echo $key)"; case "$key" in ''|'#'*) continue ;; esac
    echo "$key"; echo "PICK[$2_$key]=$(echo $def)" >&3; printf 'LABEL[%s_%s]=%q\n' "$2" "$key" "$(echo $label)" >&3
  done < "$f"
}
LISTS="$(mktemp)"
APP_KEYS="$(load_list apps.list app 3>>"$LISTS" | tr '\n' ' ')"
AI_KEYS="$(load_list ai.list ai 3>>"$LISTS" | tr '\n' ' ')"
source "$LISTS"; rm -f "$LISTS"
[ -f "$RETRO_DIR/current" ] && THEME="$(cat "$RETRO_DIR/current")"

set_checks() {  # set_checks "<keys in the list>" "<checked keys>"
  local k; for k in $1; do PICK[$k]=0; done
  for k in $2; do PICK[$k]=1; done
}

i=0
while :; do
  case "${STEPS[$i]}" in
  pre-flight)
    d $i --title " pre-flight " --yes-label "Next" --no-label "Quit" --yesno \
"\Zb\Z1   ·  .   *     RETRO ORBIT  ·  mission control   .  ·\Zn

  internet ........ $NET
  free space ...... $FREE
  root filesystem . $FS $([ "$SNAP_OK" = 1 ] && echo '(snapshots possible)')
  GRUB ............ $GRUB
  battery ......... $BAT
  NVIDIA GPU ...... $([ "$GPU" = nvidia ] && echo yes || echo no)
  disk encryption . $([ "$LUKS" = yes ] && echo 'yes (LUKS)' || echo 'no — needs a reinstall, see README')
  Hyprland ........ $HYPR

  Setup installs Hyprland and about 60 packages from the Arch
  repos, plus wlogout from the AUR. Pick what you want on the
  next screens, then review everything before anything installs.

  Keys: arrows move · SPACE checks · TAB buttons · ENTER next" 21 70 && i=1 || exit 0
    [ "$NET" = yes ] || { dialog --msgbox "No internet: connect first (nmtui or iwctl), then run this again." 6 60; exit 1; }
    ;;
  theme)
    items=(); for t in "orbit:navy + orange" "expedition:blue + sunset" "red-planet:navy + mars red" "nebula:deep purple" \
      "aurora:forest green" "earthrise:ocean + land" "solar:golden yellow" "stardust:bubblegum pink" "eclipse:black + white"; do
      items+=("${t%%:*}" "${t#*:}" "$([ "${t%%:*}" = "$THEME" ] && echo on || echo off)"); done
    r="$(d $i --title " theme " --radiolist "Color theme (switch later: SUPER+SPACE → Appearance):" 17 60 9 "${items[@]}")" \
      && { THEME="$r"; i=$((i+1)); } || i=$((i-1)) ;;
  design)
    r="$(d $i --title " design " --radiolist "Look of the bar, menus, lock and login screens:" 10 64 2 \
      retro "btop / ASCII-art boxes" "$([ $DESIGN = retro ] && echo on || echo off)" \
      new-age "stripes and sticker badges" "$([ $DESIGN = new-age ] && echo on || echo off)")" || { i=$((i-1)); continue; }
    [ "$r" = "$DESIGN" ] || LAYOUT="$([ "$r" = retro ] && echo btop || echo classic)"; DESIGN="$r"
    if [ "$DESIGN" = retro ]; then
      L=(btop "┌─ ■■■□ cpu ── 1 2 3 ── 14:20 ─┐" panels "┌──────┐ ┌────────┐ ┌──────┐")
    else
      L=(classic "( ● 1 2 3 ······· 14:20 )" islands "( 1 2 3 )  ( 14:20 )  ( ■ )" patches "[1][2][3]    [14:20]  [■]" split "( 1 2 3 )          ( 14:20 )")
    fi
    items=(); for ((j=0; j<${#L[@]}; j+=2)); do items+=("${L[j]}" "${L[j+1]}" "$([ "${L[j]}" = "$LAYOUT" ] && echo on || echo off)"); done
    r="$(d $i --title " bar layout " --radiolist "Bar layout (SUPER+ALT+B changes it later):" 13 64 $(( ${#L[@]} / 2 )) "${items[@]}")" || continue
    LAYOUT="$r"; i=$((i+1)) ;;
  desktop)
    K="widgets live anim solid autohide clock24 sounds fuel"
    r="$(d $i --separate-output --title " desktop " --checklist "SPACE checks / unchecks:" 17 76 8 \
      widgets  "desktop widgets: clock, weather, calendar, telemetry" "$(on widgets)" \
      live     "animated wallpaper $([ "$BAT" = yes ] && echo '(on the charger only)' || echo '(plays all the time)')" "$(on live)" \
      anim     "docking window animations" "$(on anim)" \
      solid    "solid windows (100% opaque)" "$(on solid)" \
      autohide "auto-hide the bar on empty workspaces" "$(on autohide)" \
      clock24  "24-hour clock (off = 12-hour)" "$(on clock24)" \
      sounds   "UI sounds: volume, screenshot, login chime" "$(on sounds)" \
      fuel     "low-battery alerts + charger chime" "$(on fuel)")" || { i=$((i-1)); continue; }
    set_checks "$K" "$r"; i=$((i+1)) ;;
  system)
    K="login apps grub splash logo snapshots"; NV=(); [ "$GPU" = nvidia ] && { K+=" nvidia"; NV=(nvidia "NVIDIA driver (nvidia-open) + Hyprland settings" "$(on nvidia)"); }
    r="$(d $i --separate-output --title " system (needs your password) " --checklist "SPACE checks / unchecks:" 16 78 7 \
      login     "login screen (SDDM) in your theme" "$(on login)" \
      apps      "GTK / Qt apps (Thunar, settings) in theme colors" "$(on apps)" \
      grub      "boot menu (GRUB)$([ "$GRUB" = yes ] || echo ' - not found here')" "$(on grub)" \
      splash    "boot splash animation (Plymouth)" "$(on splash)" \
      logo      "mission badge instead of the Arch logo at boot" "$(on logo)" \
      snapshots "btrfs snapshot before every update$([ "$SNAP_OK" = 1 ] || echo ' - needs btrfs + GRUB')" "$(on snapshots)" "${NV[@]}")" \
      || { i=$((i-1)); continue; }
    set_checks "$K" "$r"; i=$((i+1)) ;;
  extras)
    r="$(d $i --title " terminal greeting " --radiolist "What a new terminal shows:" 11 70 3 \
      orbit "orbit-fetch: pixel planet + system info" "$([ $FETCH = orbit ] && echo on || echo off)" \
      poke  "pokéfetch: random Pokémon + system info" "$([ $FETCH = poke ] && echo on || echo off)" \
      none  "nothing" "$([ $FETCH = none ] && echo on || echo off)")" || { i=$((i-1)); continue; }
    FETCH="$r"; PICK[fetch]=0; PICK[pokefetch]=0
    case "$FETCH" in orbit) PICK[fetch]=1 ;; poke) PICK[pokefetch]=1 ;; esac
    need() { [ "${PICK[app_$1]:-0}" = 1 ] || command -v "$2" >/dev/null 2>&1 || echo " - $3 not picked"; }
    K="starship spotify vencord obsidian steam"
    r="$(d $i --separate-output --title " extras " --checklist \
"Each one installs the app and its themer, and turns the theme on.
Millennium needs Steam (apps step)." 16 78 5 \
      starship "starship shell prompt in theme colors" "$(on starship)" \
      spotify  "Spotify + Spicetify, themed" "$(on spotify)" \
      vencord  "Vesktop: Discord with Vencord, themed" "$(on vencord)" \
      obsidian "Obsidian theme (every vault)$(need obsidian obsidian Obsidian)" "$(on obsidian)" \
      steam    "Millennium: Steam theme$(need steam steam Steam)" "$(on steam)")" || continue
    set_checks "$K" "$r"; i=$((i+1)) ;;
  personal)
    K="wallpapers previews wallcolors fonts browsers power"
    r="$(d $i --separate-output --title " personal " --checklist "SPACE checks / unchecks:" 16 78 6 \
      wallpapers "wallpaper picker + a ~/Wallpapers folder to drop images in" "$(on wallpapers)" \
      previews   "theme picker as a grid of previews" "$(on previews)" \
      wallcolors "Custom theme: colors taken from a wallpaper" "$(on wallcolors)" \
      fonts      "8 extra Nerd Fonts for the font switcher (~150 MB)" "$(on fonts)" \
      browsers   "Chromium / Brave / Chrome toolbar in theme colors" "$(on browsers)" \
      power      "power profiles: saver / balanced / performance" "$(on power)")" || { i=$((i-1)); continue; }
    set_checks "$K" "$r"
    if [ "${PICK[widgets]}" = 1 ]; then
      CITY="$(d $i --title " weather + ISS cards " --inputbox "Your city, for the weather card and the ISS card's distance
(empty: skip; later: SUPER+SPACE → Setup → Location):" 10 70 "$CITY")" || continue
      CAL="$(d $i --title " calendar card " --inputbox "Your calendar's private iCal link, for the calendar card.
Google: Settings → your calendar → Secret address in iCal format.
(empty: skip; later: SUPER+SPACE → Setup → Calendar link)" 12 82 "$CAL")" || continue
    fi
    i=$((i+1)) ;;
  apps)
    [ -n "$APP_KEYS" ] || { i=$((i+1)); continue; }
    items=(); for k in $APP_KEYS; do items+=("$k" "${LABEL[app_$k]}" "$(on app_$k)"); done
    K=""; for k in $APP_KEYS; do K+="app_$k "; done
    r="$(d $i --separate-output --title " apps " --checklist "Apps to install (SPACE checks / unchecks; the list scrolls):" 22 70 14 "${items[@]}")" \
      || { i=$((i-1)); continue; }
    set_checks "$K" "$(for k in $r; do echo "app_$k"; done)"; i=$((i+1)) ;;
  ai)
    [ -n "$AI_KEYS" ] || { i=$((i+1)); continue; }
    items=(); for k in $AI_KEYS; do items+=("$k" "${LABEL[ai_$k]}" "$(on ai_$k)"); done
    K=""; for k in $AI_KEYS; do K+="ai_$k "; done
    r="$(d $i --separate-output --title " ai tools " --checklist \
"Local models and coding agents. Nothing asks for an API key now:
each tool signs in or picks its provider the first time you run it." 20 76 9 "${items[@]}")" \
      || { i=$((i-1)); continue; }
    set_checks "$K" "$(for k in $r; do echo "ai_$k"; done)"; i=$((i+1)) ;;
  install)
    yes_list=""; no_list=""
    app_list=""; for a in $APP_KEYS; do [ "${PICK[app_$a]}" = 1 ] && app_list+="${LABEL[app_$a]%% (*} · "; done
    for a in $AI_KEYS; do [ "${PICK[ai_$a]}" = 1 ] && app_list+="${LABEL[ai_$a]%%[:(]*} · "; done
    app_list="${app_list% · }"
    for k in widgets live anim solid autohide clock24 sounds fuel login apps grub splash logo snapshots starship fetch pokefetch spotify vencord obsidian steam wallpapers previews wallcolors fonts browsers power; do
      [ "${PICK[$k]}" = 1 ] && yes_list+="${LABEL[$k]} · " || no_list+="${LABEL[$k]} · "; done
    yes_list="${yes_list% · }"; no_list="${no_list% · }"
    d $i --title " review " --yes-label "Install" --no-label "Back" --yesno \
"  theme ....... \Zb$THEME\Zn
  design ...... $DESIGN  ·  bar: $LAYOUT
  location .... ${CITY:-not set}  ·  calendar: $([ -n "$CAL" ] && echo linked || echo 'not set')

  \Z1[■] on:\Zn
$(echo "$yes_list" | fold -s -w 60 | sed 's/^/    /')

  [ ] off:
$(echo "$no_list" | fold -s -w 60 | sed 's/^/    /')

  \Z1apps + ai:\Zn
$(echo "${app_list:-none}" | fold -s -w 60 | sed 's/^/    /')

  Install now? It takes a few minutes; sudo asks for your
  password once. Everything can be changed later with retro-theme." 28 70 && break || i=$((i-1)) ;;
  esac
done
clear

mkdir -p "$RETRO_DIR"
PICKS="$RETRO_DIR/install-picks"
# 077: the picks can hold the private calendar link (setup.sh removes it once it's saved)
( umask 077; { echo "layout=$LAYOUT"; [ -n "$CITY" ] && echo "city=$CITY"; [ -n "$CAL" ] && echo "calendar=$CAL"
  for k in "${!PICK[@]}"; do echo "$k=${PICK[$k]}"; done; } | sort > "$PICKS" )
if [ "$DRY" = 1 ]; then
  echo "theme=$THEME design=$DESIGN"; cat "$PICKS"; exit 0
fi
echo "$DESIGN" > "$RETRO_DIR/design"   # install.sh reads it

SETUP="$HERE/setup.sh"
if [ ! -f "$SETUP" ]; then
  SETUP="$(mktemp)"; curl -fsSL "$SETUP_URL" -o "$SETUP"
fi
rm -f "$RC"; orange_off
exec bash "$SETUP" --picks="$PICKS" "$THEME"
