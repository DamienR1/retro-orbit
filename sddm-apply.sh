#!/usr/bin/env bash
# Retro Orbit — write a theme's values into the SDDM theme (simple_sddm_2).
#
#   sddm-apply.sh <theme_dir> <values_file> <wallpaper.png> [setup-for-user]
#
# With setup-for-user (run as root by `retro-theme --login`): saves the originals once, then
# moves theme.conf and the background into /var/lib/retro-orbit/sddm (owned by that user) and
# links them from the theme folder. After that, theme switches update the login screen
# without a password: this script runs as the user and edits the linked files directly.
set -euo pipefail

theme_dir="$1"; values="$2"; wall="$3"; owner="${4:-}"
state=/var/lib/retro-orbit/sddm
orig_conf="$theme_dir/theme.conf"
orig_bg="$theme_dir/Backgrounds/default"

[ -e "$orig_conf" ] || { echo "SDDM theme settings not found: $orig_conf" >&2; exit 1; }

if [ -n "$owner" ]; then
  [ "$(id -u)" -eq 0 ] || { echo "setup needs root" >&2; exit 1; }
  # originals, saved once (never overwritten)
  [ -e "$orig_conf.orig" ] || [ -e "$orig_conf.kooldots" ] || cp -fL "$orig_conf" "$orig_conf.orig"
  if [ ! -e "$orig_bg.orig" ] && [ ! -e "$orig_bg.kooldots" ] && [ -e "$orig_bg" ]; then cp -fL "$orig_bg" "$orig_bg.orig"; fi
  mkdir -p "$state" "$theme_dir/Backgrounds"
  if [ ! -L "$orig_conf" ]; then
    cp -f "$orig_conf" "$state/theme.conf"
    ln -sfn "$state/theme.conf" "$orig_conf"
  fi
  if [ ! -L "$orig_bg" ]; then
    cp -f "$wall" "$state/background"
    ln -sfn "$state/background" "$orig_bg"
  fi
  for ext in jpg png; do
    if [ -e "$orig_bg.$ext" ] && [ ! -L "$orig_bg.$ext" ]; then
      [ -e "$orig_bg.$ext.orig" ] || [ -e "$orig_bg.$ext.kooldots" ] || cp -f "$orig_bg.$ext" "$orig_bg.$ext.orig"
      ln -sfn "$state/background" "$orig_bg.$ext"
    fi
  done
  chown -R "$owner": "$(dirname "$state")"
  chmod 755 "$(dirname "$state")" "$state"
  chmod 644 "$state/theme.conf" "$state/background" 2>/dev/null || true
fi

conf="$(readlink -f "$orig_conf")"
[ -w "$conf" ] || { echo "Can't write $conf (run: retro-theme --login)" >&2; exit 1; }

# make sure the file ends with a newline before anything gets appended
[ -n "$(tail -c1 "$conf")" ] && echo >> "$conf"

while IFS= read -r line; do
  case "$line" in ''|'#'*) continue ;; esac
  key="${line%%=*}"; val="${line#*=}"
  case "$val" in \"*\") val="${val#\"}"; val="${val%\"}" ;; esac
  esc="$(printf '%s' "$val" | sed 's/[\\|&]/\\&/g')"
  if grep -q "^${key}=" "$conf"; then
    sed -i "s|^${key}=.*|${key}=\"${esc}\"|" "$conf"
  else
    printf '%s="%s"\n' "$key" "$val" >> "$conf"
  fi
done < "$values"

cp -f "$wall" "$(readlink -f "$orig_bg")"
exit 0
