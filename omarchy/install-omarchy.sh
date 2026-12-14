#!/bin/bash
# Retro Orbit on Omarchy: the nine retro-* themes, the five Retro Orbit bars,
# and the community plugins that stand in for Retro Orbit's own pieces.
#
#   install-omarchy.sh [bar-style]     bar-style: sticker (default), islands, patches, btop, panels, omarchy
#
# Run it again after a git pull to update. Switch bars later with
#   orbit-bar <style>  or Super+Alt+B for the next one
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
style=${1:-sticker}
styles=(sticker islands patches btop panels omarchy)
plugins=$HOME/.config/omarchy/plugins

[[ " ${styles[*]} " == *" $style "* ]] || { echo "Unknown bar style '$style'. Pick one of: ${styles[*]}" >&2; exit 1; }

echo "Building the Retro Orbit themes..."
python3 "$here/build-themes.py" "$HOME/.config/omarchy/themes"

echo "Installing the Retro Orbit bar and stats widget..."
mkdir -p "$plugins"
rm -rf "$plugins"/orbit.bar-*            # the old one-plugin-per-style bars
for p in bar stats; do
  rm -rf "$plugins/orbit.$p"
  cp -r "$here/$p" "$plugins/orbit.$p"
done

echo "Adding plugins (Exposé overview, Game Mode Switcher)..."
while read -r id repo; do
  if [[ -d $plugins/$id ]]; then
    echo "  $id already installed"
  else
    omarchy-plugin-add "https://github.com/$repo" --enable --yes
  fi
done <<'LIST'
expose.window-overview kristofferR/omarchy-expose
silvaio.gamemode silvaio/gamemode-switcher
LIST

# The stats widgets, once, at the start of the bar's right section. The layout
# is shared by every bar style, so they show on all of them.
cfg=$HOME/.config/omarchy/shell.json
if [[ -f $cfg ]] && ! jq -e '[.. | objects | select(.id? == "orbit.stats")] | length > 0' "$cfg" >/dev/null; then
  jq '.bar.layout.right = ([{id: "orbit.stats", stat: "net"}, {id: "orbit.stats", stat: "cpu"},
        {id: "orbit.stats", stat: "mem"}, {id: "orbit.stats", stat: "disk"},
        {id: "orbit.stats", stat: "temp"}] + (.bar.layout.right // []))' "$cfg" >"$cfg.tmp" && mv "$cfg.tmp" "$cfg"
fi

mkdir -p "$HOME/.local/bin"
install -m 755 "$here/orbit-bar" "$HOME/.local/bin/orbit-bar"

# Keybindings, added once to the user's own bindings file (Omarchy keeps its defaults elsewhere)
binds=$HOME/.config/hypr/bindings.lua
if [[ -f $binds ]] && ! grep -q "Retro Orbit keys" "$binds"; then
  cat >>"$binds" <<'LUA'

-- Retro Orbit keys (added by retro-orbit/omarchy/install-omarchy.sh)
o.bind("SUPER + ALT + A", "Exposé overview", "omarchy-shell expose toggle")
o.bind("SUPER + ALT + B", "Next Retro Orbit bar", os.getenv("HOME") .. "/.local/bin/orbit-bar next")
LUA
  hyprctl reload >/dev/null
fi

[[ $(omarchy-theme-current 2>/dev/null) == Retro* ]] || omarchy-theme-set retro-orbit
"$HOME/.local/bin/orbit-bar" "$style"

echo "Done. Themes: Super+Ctrl+T. Next bar: Super+Alt+B. Overview: Super+Alt+A."
