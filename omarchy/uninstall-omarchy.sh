#!/bin/bash
# Retro Orbit on Omarchy: remove it and put back what install-omarchy.sh changed.
#
#   uninstall-omarchy.sh [--yes] [--purge]
#     --yes     don't ask
#     --purge   also delete your Retro Orbit settings (card layout, calendar link, Home Assistant token, ...)
#
# The theme, wallpaper and bar from before the first install come back (~/.config/retro-orbit/omarchy-before);
# installs older than that file go back to Omarchy's own bar and default theme. Only plugins and the
# orbit-fetch greeting that install-omarchy.sh added itself are removed.
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
source "$here/common.sh"
need_omarchy

yes="" purge=""
for a in "$@"; do
  case $a in
    --yes | -y) yes=1 ;;
    --purge) purge=1 ;;
    *) sed -n '2,11p' "$0" | sed 's/^# *//'; exit 1 ;;
  esac
done

# Millennium writes its settings when Steam closes, so the old theme wouldn't stick
if [[ -f $RD/.steam-enabled ]] && pgrep -x 'steam|steamwebhelper' >/dev/null; then
  echo "Close Steam first (Steam → Exit), then run this again. Nothing changed." >&2; exit 1
fi

if [[ -z $yes ]]; then
  echo "This removes the Retro Orbit themes, bar, desktop widgets, cursors, menu entries and keys,"
  echo "and puts back your earlier theme and bar."
  if [[ -n $purge ]]; then echo "Your Retro Orbit settings in $RD are deleted too."
  else echo "Your Retro Orbit settings in $RD stay."; fi
  read -rp "Uninstall Retro Orbit? [y/N] " ans || ans=""
  [[ $ans =~ ^[Yy] ]] || { echo "Nothing changed."; exit 0; }
fi

before() { sed -n "s/^$1=//p" "$RD/omarchy-before" 2>/dev/null || true; }
warn() { echo "  ! $*" >&2; }

if [[ -f /etc/mkinitcpio.conf.d/99-retro-orbit-splash.conf ]]; then
  echo "Putting Omarchy's boot splash back (asks for your password)..."
  "$here/boot-splash.sh" restore || warn "not restored; run: $here/boot-splash.sh restore"
fi

echo "Putting app themes back..."
"$here/app-themes.sh" restore || warn "some app themes weren't restored"

# while the theme-set hook is still installed: it puts your own prompt and cursor back
theme=$(cat "$STATE/theme.name" 2>/dev/null || true)
if [[ $theme == retro-* ]]; then
  old=$(before theme)
  [[ -n $old && -d $HOME/.config/omarchy/themes/$old || -n $old && -d ${OMARCHY_PATH:-/usr/share/omarchy}/themes/$old ]] || old=tokyo-night
  echo "Theme: $old"
  omarchy-theme-set "$old" >/dev/null 2>&1 || warn "couldn't set the theme $old"
  bg=$(before background)
  if [[ -n $bg && -f $STATE/theme/backgrounds/$bg ]]; then omarchy-theme-bg-set "$STATE/theme/backgrounds/$bg" >/dev/null 2>&1 || true; fi
fi

echo "Removing the bar, stats and desktop widgets..."
bar=$(before bar)
if [[ $(jq -r '.bar.id // ""' "$SHELL_JSON" 2>/dev/null) == orbit.bar ]]; then
  omarchy bar use "${bar:-omarchy.bar}" >/dev/null 2>&1 || omarchy bar reset >/dev/null || warn "couldn't switch the bar back"
fi
for p in orbit.widgets orbit.stats; do omarchy-plugin-disable "$p" >/dev/null 2>&1 || true; done
edit_shell_json 'if (.bar | type) == "object" then .bar.layout |= map_values(map(select(.id? != "orbit.stats"))) else . end
  | .plugins |= map(select(.id? | . != "orbit.bar" and . != "orbit.stats" and . != "orbit.widgets"))' || warn "couldn't edit $SHELL_JSON"
rm -rf "$PLUGINS/orbit.bar" "$PLUGINS/orbit.stats" "$PLUGINS/orbit.widgets"
binds=$HOME/.config/hypr/bindings.lua
added=$(before plugin)
for p in $added; do
  omarchy-plugin-remove "$p" --yes >/dev/null 2>&1 || warn "couldn't remove the plugin $p"
done
if [[ -f $binds ]]; then
  sed -i -e '/^-- Retro Orbit keys (added by/d' -e '/^o\.bind(.*omarchy-shell orbit-widgets toggle/d' \
    -e '/^o\.bind(.*\/\.local\/bin\/orbit-bar next/d' "$binds"
  [[ -d $PLUGINS/expose.window-overview ]] || sed -i '/^o\.bind(.*omarchy-shell expose toggle/d' "$binds"
fi
python3 -I "$here/menu-entries.py" --remove "$HOME/.config/omarchy/extensions/omarchy-menu.jsonc"

echo "Removing themes, cursors and hooks..."
rm -f "$HOME"/.config/omarchy/hooks/{theme-set,battery-low,post-boot}.d/50-retro-orbit
for p in "$here"/../themes/*.palette; do
  t=retro-$(basename "$p" .palette)
  rm -rf "$HOME/.config/omarchy/themes/$t" "$HOME/.local/state/omarchy/theme-backgrounds/$t"
done
for d in "$here"/../extras/cursors/*-Cursor; do rm -rf "$HOME/.local/share/icons/$(basename "$d")"; done
rm -f "$HOME/.config/fastfetch/retro-orbit.jsonc" "$HOME/.config/omarchy/orbit-bar-style"
fetch=$HOME/.local/share/orbit-fetch-src/uninstall.sh
if [[ $(before fetch) == yes && -f $fetch ]]; then bash "$fetch" >/dev/null || warn "couldn't remove orbit-fetch; run: bash $fetch"; fi

if [[ -n $purge ]]; then
  rm -rf "$RD"
else
  # only what the installer keeps there for itself; a link is never followed
  for x in templates extras themes; do [[ -L $RD/$x ]] && rm -f "$RD/$x"; done
  rm -f "$RD"/{omarchy-before,omarchy-installed,starship.toml.orig,cursor-theme.orig,cursor-theme.orig.index,.steam-skip}
fi

restart_shell
rm -f "$HOME/.local/bin/orbit-bar" "$HOME/.local/bin/orbit-setup"   # last: the menu may have started this through it

echo "Retro Orbit is removed."
[[ -n $purge || ! -d $RD ]] || echo "Settings kept in $RD (a calendar link or Home Assistant token there is private). Delete them: rm -r $RD"
[[ -n $added ]] || for p in expose.window-overview silvaio.gamemode; do
  [[ ! -d $PLUGINS/$p ]] || echo "Left in place, in case you use it: omarchy plugin remove $p"
done
echo "To install again: $here/install-omarchy.sh"
