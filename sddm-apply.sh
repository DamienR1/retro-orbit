#!/usr/bin/env bash
# Retro Orbit — write a theme's values into the SDDM theme (run as root via retro-theme --login).
#   sddm-apply.sh <theme_dir> <values_file> <wallpaper.png>
# Saves the original theme.conf once as theme.conf.kooldots. Only settings and the background change.
set -euo pipefail

theme_dir="$1"; values="$2"; wall="$3"
conf="$theme_dir/theme.conf"

[ -f "$conf" ] || { echo "SDDM theme settings not found: $conf" >&2; exit 1; }
[ -f "$conf.kooldots" ] || cp -f "$conf" "$conf.kooldots"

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

mkdir -p "$theme_dir/Backgrounds"
[ -e "$theme_dir/Backgrounds/default.kooldots" ] || cp -f "$theme_dir/Backgrounds/default" "$theme_dir/Backgrounds/default.kooldots" 2>/dev/null || true
cp -f "$wall" "$theme_dir/Backgrounds/default"
for ext in jpg png; do
  [ -e "$theme_dir/Backgrounds/default.$ext" ] && cp -f "$wall" "$theme_dir/Backgrounds/default.$ext"
done
exit 0
