#!/bin/bash
# Retro Orbit app themes on Omarchy, in the current retro-* theme's colors. Run by the theme-set
# hook on every theme switch, and by install-omarchy.sh. Quiet; a step it can't do itself ends in
# one notification saying what to click.
#   Discord: retro-orbit-system24.theme.css, the colors only, for use with refact0r's system24
#            (your system24 stays as it is); written into every Vencord-based client
#   Steam:   the Retro Orbit skin for Millennium, in every Steam install
#   Spotify: the Retro Orbit Spicetify theme, once Spicetify is installed
# app-themes.sh restore: take all three off again (uninstall-omarchy.sh)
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

if [[ ${1:-} == restore ]]; then   # uninstall-omarchy.sh: every app back to its own look
  # shellcheck source=../lib/apps.sh
  source "$repo/lib/apps.sh"
  for d in $(discord_dirs); do
    rm -f "$d"/themes/retro-orbit-system24.theme.css "$d"/themes/.retro-orbit-system24-*
    [[ ! -s $d/settings/settings.json ]] || python3 -I - "$d/settings/settings.json" <<'PY'
import json, sys
p = sys.argv[1]
d = json.load(open(p))
if "enabledThemes" in d:
    d["enabledThemes"] = [t for t in d["enabledThemes"] if t != "retro-orbit-system24.theme.css"]
    json.dump(d, open(p, "w"), indent=4)
PY
  done
  if [[ -s $MILLENNIUM_CFG ]]; then
    python3 -I - "$MILLENNIUM_CFG" "$(cat "$STATE/steam-theme.before" 2>/dev/null || echo default)" "$STEAM_THEME" <<'PY'
import json, sys
p, old, name = sys.argv[1:4]
d = json.load(open(p))
if d.get("themes", {}).get("activeTheme") == name:
    d["themes"]["activeTheme"] = old
    json.dump(d, open(p, "w"), indent=4)
PY
  fi
  for d in $(steam_dirs); do rm -rf "$d/millennium/themes/$STEAM_THEME" "$d/steamui/skins/$STEAM_THEME"; done
  if [[ -f $STATE/.spotify-enabled ]] && command -v spicetify >/dev/null 2>&1; then
    mapfile -t old <"$STATE/spicetify-theme.before" 2>/dev/null || old=()
    spicetify -q config current_theme "${old[0]:-}" color_scheme "${old[1]:-}" >/dev/null 2>&1
    if [[ -n ${old[0]:-} ]]; then spicetify -q --no-restart apply; else spicetify -q --no-restart restore; fi >/dev/null 2>&1
    rm -rf "$(dirname "$(spicetify -c 2>/dev/null)")/Themes/RetroOrbit"
  fi
  rm -f "$STATE"/.spotify-noted "$STATE"/.steam-enabled "$STATE"/steam-theme.before "$STATE"/.spotify-enabled "$STATE"/spicetify-theme.before
  exit 0
fi

if [[ ${1:-} == setup-spotify ]]; then   # orbit-setup spotify, in a terminal
  command -v spicetify >/dev/null || { echo "Install Spicetify first: yay -S spicetify-bin"; exit 1; }
  dir=$(spicetify config spotify_path 2>/dev/null | tail -n1)
  [[ -n $dir && -d $dir/Apps ]] || { echo "Spicetify can't find Spotify. Open Spotify once and sign in, then run this again."; exit 1; }
  if [[ ! -w $dir || ! -w $dir/Apps ]]; then   # as Spicetify's own guide says for a Spotify in /opt
    echo "Spicetify needs to write in $dir (asks for your password)."
    sudo chmod a+wr "$dir" && sudo chmod -R a+wr "$dir/Apps" || exit 1
  fi
  rm -f "$STATE/.spotify-enabled"
  "$0"
  for _ in {1..60}; do
    [[ -f $STATE/.spotify-enabled ]] && { echo "Spotify is themed and follows your theme. Restart it if it's open."; exit 0; }
    sleep 1
  done
  echo "Spicetify couldn't patch Spotify. See why: spicetify backup apply"; exit 1
fi

theme=$(cat "$HOME/.local/state/omarchy/current/theme.name" 2>/dev/null || true)
[[ $theme == retro-* && -f $RETRO_DIR/themes/${theme#retro-}.palette ]] || exit 0
NAME=${theme#retro-}

themes() { for f in "$RETRO_DIR"/themes/*.palette; do basename "$f" .palette; done; }
render() {  # render <template> <output>, as retro-theme.sh does (palette variables loaded)
  local tpl="$RETRO_DIR/templates/$1" out="$2" script="" k v h rgb
  [[ ! -f $repo/variants/retro/templates/$1 ]] || tpl=$repo/variants/retro/templates/$1   # Omarchy has the retro design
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
SPICE_CSS=$repo/variants/retro/extras/spicetify/user.css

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
spotify=$(spicetify config spotify_path 2>/dev/null | tail -n1)
if [[ -n $spotify && -d $spotify/Apps ]]; then
  SPICE_THEME_DIR=$(dirname "$(spicetify -c 2>/dev/null)")/Themes/RetroOrbit
  write_spicetify_theme
  if [[ ! -e $STATE/spicetify-theme.before && $(spicetify config current_theme 2>/dev/null) != RetroOrbit ]]; then
    { spicetify config current_theme; spicetify config color_scheme; } >"$STATE/spicetify-theme.before" 2>/dev/null
  fi
  spicetify -q config current_theme RetroOrbit color_scheme "$NAME" inject_theme_js 1 >/dev/null 2>&1
  if [[ ! -f $STATE/.spotify-enabled ]] || ! write_spotify_live; then
    if [[ -w $spotify && -w $spotify/Apps ]]; then
      ( spicetify -q backup; spicetify -q --no-restart apply && touch "$STATE/.spotify-enabled" && write_spotify_live ) >/dev/null 2>&1 &
    elif [[ ! -f $STATE/.spotify-noted ]]; then   # /opt/spotify is root's; said once
      todo+=("Spotify: run 'orbit-setup spotify' once in a terminal (asks for your password).")
      touch "$STATE/.spotify-noted"
    fi
  fi
fi

(( ${#todo[@]} )) && note "${todo[*]}"
exit 0
