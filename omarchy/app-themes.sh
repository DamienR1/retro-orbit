#!/bin/bash
# Retro Orbit app themes on Omarchy, in the current retro-* theme's colors. Run by the theme-set
# hook on every theme switch, and by install-omarchy.sh. Quiet; a step it can't do itself ends in
# one notification saying what to click.
#   Discord: retro-orbit-system24.theme.css, the colors only, for use with refact0r's system24
#            (your system24 stays as it is); written into every Vencord-based client
#   Steam:   the Retro Orbit skin for Millennium, in every Steam install
#   Spotify: the Retro Orbit Spicetify theme, once Spicetify is installed
# Uses the Arch version's app code (lib/apps.sh) from this repo.
set -u

repo=$(cd "$(dirname "$0")/.." && pwd)
CFG_HOME=${XDG_CONFIG_HOME:-$HOME/.config}
# lib/apps.sh keeps its notes in RETRO_DIR and reads templates/, extras/ and themes/ from there:
# ~/.config/retro-orbit, with those three linked to this repo (as on Arch, where they are copies)
RETRO_DIR=$CFG_HOME/retro-orbit
mkdir -p "$RETRO_DIR"
for x in templates extras themes; do [[ -e $RETRO_DIR/$x ]] || ln -s "$repo/$x" "$RETRO_DIR/$x"; done
STATE=$RETRO_DIR

theme=$(cat "$HOME/.local/state/omarchy/current/theme.name" 2>/dev/null || true)
[[ $theme == retro-* && -f $RETRO_DIR/themes/${theme#retro-}.palette ]] || exit 0
NAME=${theme#retro-}

themes() { for f in "$RETRO_DIR"/themes/*.palette; do basename "$f" .palette; done; }
render() {  # render <template> <output>, as retro-theme.sh does (palette variables loaded)
  local tpl="$RETRO_DIR/templates/$1" out="$2" script="" k v h rgb
  mkdir -p "${out%/*}"
  for k in NAME LABEL FILE MISSION BG BG2 FG ACCENT ON_ACCENT ACCENT2 WARN COOL MUTED BAR_BORDER LAUNCHER_BG LAUNCHER_FG INPUT_BG BAR_BG BAR_FG BAR_OUTLINE BAR_ACTIVE BAR_ACTIVE_FG BAR_DOT BAR_PILL BAR_PILL_FG STRIPE1 STRIPE2 STRIPE3 STRIPE4 MENU_SEL MENU_SEL_FG APP_SEL APP_SEL_FG CLOCK_TIME FONT; do
    script+="s|{{${k}}}|${!k:-}|g;"
  done
  for k in BG BG2 FG ACCENT ON_ACCENT ACCENT2 WARN COOL MUTED BAR_BG BAR_FG BAR_OUTLINE BAR_ACTIVE BAR_ACTIVE_FG BAR_DOT BAR_PILL BAR_PILL_FG STRIPE1 STRIPE2 STRIPE3 STRIPE4 MENU_SEL MENU_SEL_FG APP_SEL APP_SEL_FG; do
    v="${!k:-#000000}"; h="${v#\#}"; printf -v rgb '%d;%d;%d' "0x${h:0:2}" "0x${h:2:2}" "0x${h:4:2}"
    script+="s|{{${k}_HEX}}|$h|g;s|{{${k}_RGB}}|$rgb|g;s|{{${k}_RGBC}}|${rgb//;/,}|g;"
  done
  sed "$script" "$tpl" >"$out"
}
todo=()
note() { omarchy-notification-send -g 󰏘 -u normal "Retro Orbit app themes" "$*" >/dev/null 2>&1 || true; }

# shellcheck source=/dev/null
source "$RETRO_DIR/themes/$NAME.palette"
FONT=${FONT:-JetBrainsMono Nerd Font}
# shellcheck source=../lib/apps.sh
source "$repo/lib/apps.sh"

# Discord: the colors file, switched on once (right after system24 when that is on)
for d in $(discord_dirs); do
  render discord-system24.theme.css "$d/themes/retro-orbit-system24.theme.css"
  [[ -f $d/themes/.retro-orbit-system24-enabled ]] && continue
  if discord_running; then
    # said once: a running Discord can't be switched over from outside
    [[ -f $d/themes/.retro-orbit-system24-noted ]] ||
      todo+=("Discord: turn on 'Retro Orbit colors for system24' in Settings → Themes.")
    touch "$d/themes/.retro-orbit-system24-noted"
  else
    mkdir -p "$d/settings"
    python3 -I - "$d/settings/settings.json" <<'PY' && touch "$d/themes/.retro-orbit-system24-enabled"
import json, os, sys
p = sys.argv[1]
d = json.load(open(p)) if os.path.exists(p) and os.path.getsize(p) else {}
t = d.setdefault("enabledThemes", [])
if "retro-orbit-system24.theme.css" not in t:
    t.append("retro-orbit-system24.theme.css")   # last, so it loads after system24
json.dump(d, open(p, "w"), indent=4)
PY
  fi
done

# Steam (Millennium): the skin in every Steam install; made the active theme once, while Steam is closed
if [[ -n $(steam_dirs) ]]; then
  write_steam_theme
  if [[ ! -f $STATE/.steam-enabled ]] && millennium_installed; then
    if steam_activate; then touch "$STATE/.steam-enabled"
    else todo+=("Steam: pick 'Retro Orbit' once in Steam Settings → Millennium → Themes."); fi
  fi
fi

# Spotify (Spicetify): every color scheme in one theme, this one picked; open Spotify recolors
# when you click into it. The first time, Spicetify patches Spotify (in the background).
if command -v spicetify >/dev/null 2>&1 && spicetify path spotify >/dev/null 2>&1; then
  SPICE_THEME_DIR=$(dirname "$(spicetify -c 2>/dev/null)")/Themes/RetroOrbit
  write_spicetify_theme
  spicetify -q config current_theme RetroOrbit color_scheme "$NAME" inject_theme_js 1 >/dev/null 2>&1
  if [[ ! -f $STATE/.spotify-enabled ]] || ! write_spotify_live; then
    touch "$STATE/.spotify-enabled"
    ( spicetify -q backup >/dev/null 2>&1; spicetify -q --no-restart apply >/dev/null 2>&1 && write_spotify_live ) >/dev/null 2>&1 &
  fi
fi

(( ${#todo[@]} )) && note "${todo[*]}"
exit 0
