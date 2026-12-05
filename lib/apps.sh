#!/usr/bin/env bash
# Retro Orbit — sourced by retro-theme.sh; uses its globals (RETRO_DIR, HYPR, CFG_HOME) and render().
# App themes: Discord (Vencord/Vesktop), Steam (Millennium), Spotify (Spicetify).

# ---------------- Spotify (Spicetify) + Discord (Vesktop / Vencord) ----------------
SPICE_THEME_DIR="$CFG_HOME/spicetify/Themes/RetroOrbit"
discord_dirs() {  # every Vencord-based client config folder that exists
  local d
  for d in "$CFG_HOME/vesktop" "$CFG_HOME/Vencord" "$CFG_HOME/equibop" \
           "$HOME/.var/app/dev.vencord.Vesktop/config/vesktop" \
           "$HOME/.var/app/com.discordapp.Discord/config/Vencord"; do
    [ -d "$d" ] && echo "$d"
  done
}
discord_running() { pgrep -xi 'vesktop|equibop|discord|discordcanary|discordptb|electron.*vesktop' >/dev/null 2>&1; }

# ---- Steam (Millennium) ----
STEAM_THEME="RetroOrbit"   # folder name Millennium lists (letters/digits only)
MILLENNIUM_CFG="$CFG_HOME/millennium/config.json"
steam_dirs() {  # every Steam install folder, once each
  local d r seen=""
  for d in "$HOME/.local/share/Steam" "$HOME/.steam/steam" "$HOME/.steam/root" \
           "$HOME/.var/app/com.valvesoftware.Steam/.local/share/Steam"; do
    [ -d "$d/steamui" ] || [ -d "$d/millennium" ] || continue
    r="$(readlink -f "$d")"
    case " $seen " in *" $r "*) continue ;; esac
    seen+=" $r"; echo "$r"
  done
}
steam_running() { pgrep -x 'steam|steamwebhelper' >/dev/null 2>&1; }
millennium_installed() { [ -d /usr/lib/millennium ] || [ -f "$MILLENNIUM_CFG" ]; }
write_steam_theme() {  # palette loaded; writes the skin into every Steam install
  local d out f tmp
  tmp="$(mktemp -d)"
  render steam/colors.css "$tmp/colors.css"
  for f in libraryroot.custom.css webkit.css friends.custom.css; do
    render "steam/$f" "$tmp/$f.body"
    cat "$tmp/colors.css" "$tmp/$f.body" > "$tmp/$f"
  done
  for d in $(steam_dirs); do
    for out in "$d/millennium/themes/$STEAM_THEME" "$d/steamui/skins/$STEAM_THEME"; do
      # older Millennium versions read steamui/skins; only fill it if that folder is already there
      case "$out" in */steamui/skins/*) [ -d "$d/steamui/skins" ] || continue ;; esac
      mkdir -p "$out"
      cp -f "$RETRO_DIR/extras/steam/skin.json" "$out/skin.json"
      cp -f "$tmp/libraryroot.custom.css" "$tmp/webkit.css" "$tmp/friends.custom.css" "$out/"
    done
  done
  rm -rf "$tmp"
}
steam_activate() {  # make Retro Orbit Millennium's active theme (only while Steam is closed)
  [ -f "$MILLENNIUM_CFG" ] && command -v python3 >/dev/null 2>&1 || return 1
  steam_running && return 1
  python3 - "$MILLENNIUM_CFG" "$STEAM_THEME" "$RETRO_DIR/steam-theme.before" <<'STEAMPY'
import json, os, sys
p, name, before = sys.argv[1:4]
d = json.load(open(p))
t = d.setdefault("themes", {})
old = t.get("activeTheme") or "default"
if old != name and not os.path.exists(before):
    open(before, "w").write(old + "\n")
t["activeTheme"] = name
json.dump(d, open(p, "w"), indent=4)
STEAMPY
}

write_spicetify_theme() {  # all color schemes in one color.ini + the shared user.css
  local t
  mkdir -p "$SPICE_THEME_DIR"
  : > "$SPICE_THEME_DIR/color.ini"
  for t in $(themes); do
    ( NAME="$t"; source "$RETRO_DIR/themes/$t.palette"; render spicetify-color.ini "$RETRO_DIR/.spice-$t.ini" )
    cat "$RETRO_DIR/.spice-$t.ini" >> "$SPICE_THEME_DIR/color.ini"; rm -f "$RETRO_DIR/.spice-$t.ini"
  done
  cp -f "$RETRO_DIR/extras/spicetify/user.css" "$SPICE_THEME_DIR/user.css"
  cp -f "$RETRO_DIR/extras/spicetify/theme.js" "$SPICE_THEME_DIR/theme.js"
}

spotify_xpui() {  # where Spotify (patched by Spicetify) loads its interface from
  local p c
  p="$(spicetify path spotify 2>/dev/null | tail -n1)"
  for c in "${p:+$p/Apps/xpui}" "$HOME/.local/share/spotify-launcher/install/usr/share/spotify/Apps/xpui" \
           "/opt/spotify/Apps/xpui" "/usr/share/spotify/Apps/xpui"; do
    [ -n "$c" ] && [ -d "$c" ] && { echo "$c"; return 0; }
  done
  return 1
}

write_spotify_live() {  # palette loaded → the colors file theme.js loads when you come back to Spotify
  local x; x="$(spotify_xpui)" || return 1
  [ -f "$x/index.html" ] && [ -w "$x" ] || return 1
  render spotify-live.css "$x/retro-orbit-live.css.tmp"
  # the whole stylesheet rides along, so style updates show up live too (no Spicetify re-apply)
  cat "$RETRO_DIR/extras/spicetify/user.css" >> "$x/retro-orbit-live.css.tmp" 2>/dev/null
  mv -f "$x/retro-orbit-live.css.tmp" "$x/retro-orbit-live.css"
}

apply_media() {  # NAME + palette loaded; quiet, never asks for anything
  MEDIA_NOTE=""
  # Discord: write the theme into every Vencord-based client; switch it on once
  local d
  for d in $(discord_dirs); do
    mkdir -p "$d/themes"
    render discord.theme.css "$d/themes/retro-orbit.theme.css"
    if [ ! -f "$d/themes/.retro-orbit-enabled" ]; then
      if discord_running; then
        MEDIA_NOTE=" Discord: turn on 'Retro Orbit' once in Settings → Themes."
      elif command -v python3 >/dev/null 2>&1; then
        mkdir -p "$d/settings"
        python3 - "$d/settings/settings.json" <<'PY' && touch "$d/themes/.retro-orbit-enabled"
import json, os, sys
p = sys.argv[1]
d = json.load(open(p)) if os.path.exists(p) and os.path.getsize(p) else {}
t = d.setdefault("enabledThemes", [])
if "retro-orbit.theme.css" not in t:
    t.append("retro-orbit.theme.css")
json.dump(d, open(p, "w"), indent=4)
PY
      fi
    fi
  done
  # Spotify: only after 'retro-theme --spotify' set Spicetify up
  if [ -f "$RETRO_DIR/.spotify-enabled" ] && command -v spicetify >/dev/null 2>&1; then
    write_spicetify_theme
    spicetify -q config current_theme RetroOrbit color_scheme "$NAME" inject_theme_js 1 >/dev/null 2>&1
    # Open Spotify picks the new colors up as soon as you click into it (theme.js reloads retro-orbit-live.css)
    js_ver="$(cksum < "$RETRO_DIR/extras/spicetify/theme.js" 2>/dev/null | cut -d' ' -f1)"
    if ! write_spotify_live || [ "$js_ver" != "$(cat "$RETRO_DIR/.spotify-js-version" 2>/dev/null)" ]; then
      # A Spotify update replaced the patched files, or Retro Orbit's theme.js changed —
      # re-apply Spicetify quietly in the background (open Spotify gets it on its next start)
      echo "$js_ver" > "$RETRO_DIR/.spotify-js-version"
      ( spicetify -q backup >/dev/null 2>&1; spicetify -q --no-restart apply >/dev/null 2>&1 && write_spotify_live ) \
        >/dev/null 2>&1 &
    fi
  fi
  # Steam (Millennium): write the skin into every Steam install unless turned off
  if [ ! -f "$RETRO_DIR/.steam-skip" ] && [ -n "$(steam_dirs)" ]; then
    write_steam_theme
    if [ ! -f "$RETRO_DIR/.steam-enabled" ] && millennium_installed; then
      if steam_activate; then touch "$RETRO_DIR/.steam-enabled"
      else MEDIA_NOTE+=" Steam: pick 'Retro Orbit' once in Steam Settings → Millennium → Themes."; fi
    elif [ -f "$RETRO_DIR/.steam-enabled" ] && steam_running; then
      MEDIA_NOTE+=" Steam: restart it to see the new colors."
    fi
  fi
}
