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

# Retro colors: cream on navy, orange accents (the 8 colors a Linux TTY has)
RC="$(mktemp)"; trap 'rm -f "$RC"' EXIT
cat > "$RC" <<'EOF'
use_shadow = OFF
use_colors = ON
screen_color = (YELLOW,BLUE,ON)
dialog_color = (WHITE,BLUE,OFF)
title_color = (YELLOW,BLUE,ON)
border_color = (YELLOW,BLUE,OFF)
border2_color = (YELLOW,BLUE,OFF)
button_active_color = (WHITE,RED,ON)
button_inactive_color = (WHITE,BLUE,OFF)
button_key_active_color = (WHITE,RED,ON)
button_key_inactive_color = (YELLOW,BLUE,ON)
button_label_active_color = (WHITE,RED,ON)
button_label_inactive_color = (WHITE,BLUE,ON)
menubox_color = (WHITE,BLUE,OFF)
menubox_border_color = (YELLOW,BLUE,OFF)
menubox_border2_color = (YELLOW,BLUE,OFF)
item_color = (WHITE,BLUE,OFF)
item_selected_color = (WHITE,RED,ON)
tag_color = (YELLOW,BLUE,ON)
tag_selected_color = (WHITE,RED,ON)
tag_key_color = (YELLOW,BLUE,ON)
tag_key_selected_color = (WHITE,RED,ON)
check_color = (YELLOW,BLUE,ON)
check_selected_color = (WHITE,RED,ON)
inputbox_color = (WHITE,BLUE,OFF)
inputbox_border_color = (YELLOW,BLUE,OFF)
uarrow_color = (YELLOW,BLUE,ON)
darrow_color = (YELLOW,BLUE,ON)
itemhelp_color = (WHITE,BLUE,OFF)
EOF
export DIALOGRC="$RC"

STEPS=(pre-flight theme design desktop system extras apps ai install)
step_title() { printf 'RETRO ORBIT ── installer ── step %s/%s: %s' "$(( $1 + 1 ))" "${#STEPS[@]}" "${STEPS[$1]}"; }
# d <step> <dialog args…> → the choice on stdout; returns dialog's status (0 next, 1 back, 255 esc)
d() { local s="$1"; shift
  dialog --colors --backtitle "$(step_title "$s")" --ok-label "Next" --cancel-label "Back" "$@" 3>&1 1>&2 2>&3 3>&-; }
on() { [ "${PICK[$1]}" = 1 ] && echo on || echo off; }
declare -A LABEL=([widgets]="widgets" [live]="animated wallpaper" [anim]="animations" [solid]="solid windows" [autohide]="auto-hide bar"
  [clock24]="24-hour clock" [sounds]="UI sounds" [fuel]="battery alerts" [login]="login screen" [apps]="GTK/Qt apps" [grub]="GRUB menu"
  [splash]="boot splash" [logo]="boot logo" [snapshots]="snapshots" [starship]="starship" [fetch]="orbit-fetch" [spotify]="Spotify" [steam]="Steam")

# ---- pre-flight: what this PC has decides which options make sense
NET="no"; curl -fsI --max-time 5 https://archlinux.org >/dev/null 2>&1 && NET="yes"
FREE="$(df -h --output=avail "$HOME" | tail -1 | tr -d ' ')"
FS="$(findmnt -no FSTYPE / 2>/dev/null || echo ?)"
GRUB="no"; { [ -d /boot/grub ] || command -v grub-mkconfig >/dev/null 2>&1; } && GRUB="yes"
BAT="no"; ls /sys/class/power_supply/*/type 2>/dev/null | xargs -r cat | grep -q Battery && BAT="yes"
HYPR="not yet (setup installs it)"; command -v Hyprland >/dev/null 2>&1 && HYPR="$(Hyprland --version 2>/dev/null | head -1 | cut -c1-40)"
SNAP_OK=0; [ "$FS" = btrfs ] && [ "$GRUB" = yes ] && SNAP_OK=1

declare -A PICK=(
  [widgets]=1 [live]=0 [anim]=1 [solid]=1 [autohide]=0 [clock24]=1 [sounds]=1 [fuel]="$([ "$BAT" = yes ] && echo 1 || echo 0)"
  [login]=1 [apps]=1 [grub]="$([ "$GRUB" = yes ] && echo 1 || echo 0)" [splash]=1 [logo]=0 [snapshots]="$SNAP_OK"
  [starship]=1 [fetch]=1 [spotify]=0 [steam]=0
)
THEME=orbit; DESIGN=retro; LAYOUT=btop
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
"\Zb\Z3   ·  .   *     RETRO ORBIT  ·  mission control   .  ·\Zn

  internet ........ $NET
  free space ...... $FREE
  root filesystem . $FS $([ "$SNAP_OK" = 1 ] && echo '(snapshots possible)')
  GRUB ............ $GRUB
  battery ......... $BAT
  Hyprland ........ $HYPR

  Setup installs Hyprland and about 60 packages from the Arch
  repos, plus wlogout from the AUR. Pick what you want on the
  next screens, then review everything before anything installs.

  Keys: arrows move · SPACE checks · TAB buttons · ENTER next" 19 70 && i=1 || exit 0
    [ "$NET" = yes ] || { dialog --msgbox "No internet: connect first (nmtui or iwctl), then run this again." 6 60; exit 1; }
    ;;
  theme)
    items=(); for t in "orbit:navy + orange" "expedition:blue + sunset" "red-planet:navy + mars red" "nebula:deep purple" \
      "aurora:forest green" "earthrise:ocean + land" "solar:golden yellow" "stardust:bubblegum pink" "eclipse:black + white"; do
      items+=("${t%%:*}" "${t#*:}" "$([ "${t%%:*}" = "$THEME" ] && echo on || echo off)"); done
    r="$(d $i --title " theme " --radiolist "Color theme (switch any time later with SUPER+W):" 17 60 9 "${items[@]}")" \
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
    K="login apps grub splash logo snapshots"
    r="$(d $i --separate-output --title " system (needs your password) " --checklist "SPACE checks / unchecks:" 15 78 6 \
      login     "login screen (SDDM) in your theme" "$(on login)" \
      apps      "GTK / Qt apps (Thunar, settings) in theme colors" "$(on apps)" \
      grub      "boot menu (GRUB)$([ "$GRUB" = yes ] || echo ' - not found here')" "$(on grub)" \
      splash    "boot splash animation (Plymouth)" "$(on splash)" \
      logo      "mission badge instead of the Arch logo at boot" "$(on logo)" \
      snapshots "btrfs snapshot before every update$([ "$SNAP_OK" = 1 ] || echo ' - needs btrfs + GRUB')" "$(on snapshots)")" \
      || { i=$((i-1)); continue; }
    set_checks "$K" "$r"; i=$((i+1)) ;;
  extras)
    K="starship fetch spotify steam"
    r="$(d $i --separate-output --title " extras " --checklist "SPACE checks / unchecks:" 13 78 4 \
      starship "starship shell prompt in theme colors" "$(on starship)" \
      fetch    "orbit-fetch: pixel planet + system info in new terminals" "$(on fetch)" \
      spotify  "Spotify + Spicetify theme" "$(on spotify)" \
      steam    "Steam theme via Millennium (once Steam has run)" "$(on steam)")" || { i=$((i-1)); continue; }
    set_checks "$K" "$r"; i=$((i+1)) ;;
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
    for k in widgets live anim solid autohide clock24 sounds fuel login apps grub splash logo snapshots starship fetch spotify steam; do
      [ "${PICK[$k]}" = 1 ] && yes_list+="${LABEL[$k]} · " || no_list+="${LABEL[$k]} · "; done
    yes_list="${yes_list% · }"; no_list="${no_list% · }"
    d $i --title " review " --yes-label "Install" --no-label "Back" --yesno \
"  theme ....... \Zb$THEME\Zn
  design ...... $DESIGN  ·  bar: $LAYOUT

  \Z3[■] on:\Zn
$(echo "$yes_list" | fold -s -w 60 | sed 's/^/    /')

  [ ] off:
$(echo "$no_list" | fold -s -w 60 | sed 's/^/    /')

  \Z3apps + ai:\Zn
$(echo "${app_list:-none}" | fold -s -w 60 | sed 's/^/    /')

  Install now? It takes a few minutes; sudo asks for your
  password once. Everything can be changed later with retro-theme." 26 70 && break || i=$((i-1)) ;;
  esac
done
clear

mkdir -p "$RETRO_DIR"
PICKS="$RETRO_DIR/install-picks"
{ echo "layout=$LAYOUT"; for k in "${!PICK[@]}"; do echo "$k=${PICK[$k]}"; done; } | sort > "$PICKS"
if [ "$DRY" = 1 ]; then
  echo "theme=$THEME design=$DESIGN"; cat "$PICKS"; exit 0
fi
echo "$DESIGN" > "$RETRO_DIR/design"   # install.sh reads it

SETUP="$HERE/setup.sh"
if [ ! -f "$SETUP" ]; then
  SETUP="$(mktemp)"; curl -fsSL "$SETUP_URL" -o "$SETUP"
fi
rm -f "$RC"
exec bash "$SETUP" --picks="$PICKS" "$THEME"
