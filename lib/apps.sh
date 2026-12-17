#!/usr/bin/env bash
# Retro Orbit — sourced by retro-theme.sh; uses its globals (RETRO_DIR, HYPR, CFG_HOME) and render().
# App themes: Discord (Vencord/Vesktop), Steam (Millennium), Spotify (Spicetify).

# ---------------- Spotify (Spicetify) + Discord (Vesktop / Vencord) ----------------
SPICE_THEME_DIR="$CFG_HOME/spicetify/Themes/RetroOrbit"
SPICE_CSS="$RETRO_DIR/extras/spicetify/user.css"   # omarchy/app-themes.sh points this at the retro design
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
millennium_install() {  # the upstream release, sha256-checked (asks for your password)
  # Not the AUR millennium-bin: it leaves out libmillennium_bootstrap_x64.so, which Steam's 64-bit client
  # (steamrt64, Steam's default now) needs, so Millennium never loads there.
  local api=https://api.github.com/repos/SteamClientHomebrew/Millennium/releases/latest tag tmp f rc=1
  tag="$(curl -fsSL --max-time 20 "$api" | jq -r .tag_name)" && [ -n "$tag" ] && [ "$tag" != null ] || { echo "Couldn't reach GitHub for Millennium."; return 1; }
  tmp="$(mktemp -d)"; f="millennium-$tag-linux-x86_64"
  if curl -fsSL --max-time 300 -o "$tmp/$f.tar.gz" "https://github.com/SteamClientHomebrew/Millennium/releases/download/$tag/$f.tar.gz" \
     && curl -fsSL --max-time 20 -o "$tmp/$f.sha256" "https://github.com/SteamClientHomebrew/Millennium/releases/download/$tag/$f.sha256" \
     && (cd "$tmp" && sha256sum -c --quiet "$f.sha256"); then
    # only usr/ from the tarball, owned by root (it holds usr/lib/millennium)
    sudo tar -xzf "$tmp/$f.tar.gz" -C / --no-same-owner ./usr \
      && sudo chmod +x /usr/lib/millennium/libmillennium_pvs64 /usr/lib/millennium/libmillennium_luavm_x86 /usr/lib/millennium/libmillennium_luavm_x64 2>/dev/null
    rc=$?
  else echo "Millennium download failed or its checksum didn't match."; fi
  rm -rf "$tmp"; [ "$rc" = 0 ] && millennium_link; return "$rc"
}
millennium_link() {  # Millennium's preload links inside Steam (upstream's install.sh does the same); needs Steam's first run
  local s="$HOME/.local/share/Steam" m=/usr/lib/millennium
  [ -d "$s/ubuntu12_32" ] && [ -f "$m/libmillennium_bootstrap_x86.so" ] || return 0
  mkdir -p "$s/ubuntu12_64" "$s/steamrt64"
  ln -sfn "$m/libmillennium_bootstrap_x86.so" "$s/ubuntu12_32/libXtst.so.6"
  [ -f "$m/libmillennium_bootstrap_hhx64.so" ] && ln -sfn "$m/libmillennium_bootstrap_hhx64.so" "$s/ubuntu12_64/libXtst.so.6" \
    && ln -sfn "$m/libmillennium_hhx64.so" "$s/ubuntu12_64/libmillennium_hhx64.so"
  # the 64-bit client runs in a container that sees the host's /usr under /run/host
  [ -f "$m/libmillennium_bootstrap_x64.so" ] && ln -sfn "/run/host$m/libmillennium_bootstrap_x64.so" "$s/steamrt64/libXtst.so.6"
  [ -d "$HOME/.steam/steam" ] && touch "$HOME/.steam/steam/.cef-enable-remote-debugging"
  return 0
}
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
  command -v python3 >/dev/null 2>&1 || return 1
  steam_running && return 1
  # before Millennium's first start there's no config yet: start one, Millennium fills in the rest
  [ -f "$MILLENNIUM_CFG" ] || { mkdir -p "$(dirname "$MILLENNIUM_CFG")" && echo '{}' > "$MILLENNIUM_CFG"; } || return 1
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
  cp -f "$SPICE_CSS" "$SPICE_THEME_DIR/user.css"
  cp -f "$RETRO_DIR/extras/spicetify/theme.js" "$SPICE_THEME_DIR/theme.js"
}

spotify_xpui() {  # where Spotify (patched by Spicetify) loads its interface from
  local p c
  p="$(spicetify config spotify_path 2>/dev/null | tail -n1)"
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
  cat "$SPICE_CSS" >> "$x/retro-orbit-live.css.tmp" 2>/dev/null
  mv -f "$x/retro-orbit-live.css.tmp" "$x/retro-orbit-live.css"
  # and Spicetify's own copy, or the other design's rules stay underneath (from Spotify's next start)
  [ ! -w "$x/user.css" ] || cp -f "$SPICE_CSS" "$x/user.css"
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
