#!/bin/bash
# Retro Orbit on Omarchy: the nine retro-* themes, the Retro Orbit bar and stats,
# the desktop widgets, and the community plugins that stand in for Retro Orbit's own pieces.
#
#   install-omarchy.sh [bar-style]     bar-style: sticker (default), islands, patches, btop, panels, omarchy
#
# Update: update-omarchy.sh. Remove: uninstall-omarchy.sh. (Both also in the menu: Setup → Retro Orbit.)
# Switch bars later with orbit-bar <style>, or Super+Alt+B for the next one
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
source "$here/common.sh"
need_omarchy
style=${1:-sticker}
styles=(sticker islands patches btop panels omarchy)
plugins=$PLUGINS

[[ " ${styles[*]} " == *" $style "* ]] || { echo "Unknown bar style '$style'. Pick one of: ${styles[*]}" >&2; exit 1; }

# What was there before the first install, for uninstall-omarchy.sh
before=$RD/omarchy-before
mkdir -p "$RD"
if [[ ! -e $before && ! -d $plugins/orbit.bar ]]; then
  {
    echo "theme=$(cat "$STATE/theme.name" 2>/dev/null || true)"
    echo "background=$(basename "$(readlink "$STATE/background" 2>/dev/null || true)")"
    echo "bar=$(jq -r '.bar.id // ""' "$SHELL_JSON" 2>/dev/null || true)"
  } >"$before"
fi

echo "Building the Retro Orbit themes..."
python3 "$here/build-themes.py" "$HOME/.config/omarchy/themes"

echo "Installing the Retro Orbit bar, stats and desktop widgets..."
mkdir -p "$plugins"
rm -rf "$plugins"/orbit.bar-*            # the old one-plugin-per-style bars
for p in bar stats widgets; do build_plugin "$p" "$plugins/orbit.$p"; done
# Hermes runs on the main desktop only: hide its card where there is none (an existing choice stays)
[[ -f $HOME/.config/retro-orbit/widgets-hidden ]] || { command -v hermes >/dev/null || echo hermes; } >"$HOME/.config/retro-orbit/widgets-hidden"
omarchy-shell shell rescanPlugins >/dev/null 2>&1 || true   # a freshly copied plugin is unknown until rescanned
omarchy-plugin-enable orbit.widgets >/dev/null

echo "Adding plugins (Exposé overview, Game Mode Switcher)..."
while read -r id repo; do
  if [[ -d $plugins/$id ]]; then
    echo "  $id already installed"
  else
    omarchy-plugin-add "https://github.com/$repo" --enable --yes
    echo "plugin=$id" >>"$before"
  fi
done <<'LIST'
expose.window-overview kristofferR/omarchy-expose
silvaio.gamemode silvaio/gamemode-switcher
LIST

# The stats widgets: network speed and disk at the end of the bar's left section, CPU,
# memory and temperature at the start of its right section. Added once; a layout from an
# older install (all five on the right) is moved over. The layout is shared by every bar style.
edit_shell_json 'def left_stat: .id? == "orbit.stats" and (.stat == "net" or .stat == "disk");
  if (.bar | type) != "object" then .
  elif [.bar.layout[]?[]? | select(.id? == "orbit.stats")] | length == 0 then
    .bar.layout.left += [{id: "orbit.stats", stat: "net"}, {id: "orbit.stats", stat: "disk"}]
    | .bar.layout.right = [{id: "orbit.stats", stat: "cpu"}, {id: "orbit.stats", stat: "mem"},
        {id: "orbit.stats", stat: "temp"}] + .bar.layout.right
  else
    .bar.layout.left += [.bar.layout.right[] | select(left_stat)]
    | .bar.layout.right |= map(select(left_stat | not))
  end'

# The Retro Orbit cursors, one per theme (the theme-set hook picks the theme's own)
icons=$HOME/.local/share/icons
for d in "$here"/../extras/cursors/*-Cursor; do
  name=$(basename "$d")
  rm -rf "${icons:?}/$name"; mkdir -p "$icons"; cp -r "$d" "$icons/$name"
  while read -r alias target; do
    [[ -n $alias ]] && ln -sfn "$target" "$icons/$name/cursors/$alias"
  done <"$d/aliases"
done

mkdir -p "$HOME/.local/bin"
install -m 755 "$here/orbit-bar" "$HOME/.local/bin/orbit-bar"
sed "s|@REPO@|$(cd "$here/.." && pwd)|g" "$here/orbit-setup" >"$HOME/.local/bin/orbit-setup"
chmod 755 "$HOME/.local/bin/orbit-setup"

# Omarchy hooks: the prompt, orbit-fetch and app theme colors (Discord, Steam, Spotify: app-themes.sh)
# follow theme switches; a plain "Low battery" warning
hooks=$HOME/.config/omarchy/hooks
mkdir -p "$hooks/theme-set.d" "$hooks/battery-low.d" "$hooks/post-boot.d"
sed "s|@REPO@|$(cd "$here/.." && pwd)|" "$here/theme-set-hook" >"$hooks/theme-set.d/50-retro-orbit"
chmod 755 "$hooks/theme-set.d/50-retro-orbit"
install -m 755 "$here/battery-low-hook" "$hooks/battery-low.d/50-retro-orbit"
install -m 755 "$here/post-boot-hook" "$hooks/post-boot.d/50-retro-orbit"   # the cursor, again at each login

# orbit-fetch: a pixel planet and system info when a terminal opens (github.com/DamienR1/orbit-fetch);
# its installer hooks ~/.bashrc and turns off a plain fastfetch greeting there
if [[ ! -x $HOME/.local/bin/orbit-fetch ]]; then
  echo "Installing orbit-fetch..."
  curl -fsSL https://raw.githubusercontent.com/DamienR1/orbit-fetch/main/setup.sh | bash >/dev/null && echo "fetch=yes" >>"$before" ||
    echo "  orbit-fetch didn't install; retry: curl -fsSL https://raw.githubusercontent.com/DamienR1/orbit-fetch/main/setup.sh | bash"
fi

# Omarchy menu entries: Setup → Retro Orbit, and the blackout under Trigger → Toggle
python3 -I "$here/menu-entries.py" "$HOME/.config/omarchy/extensions/omarchy-menu.jsonc"

# Keybindings in the user's own bindings file (Omarchy keeps its defaults elsewhere);
# each line is added only if it is missing, so reruns add new keys without duplicates.
binds=$HOME/.config/hypr/bindings.lua
if [[ -f $binds ]]; then
  added=0
  # the edit key's old wording (an earlier install), so the key isn't bound twice
  sed -i '/^o.bind("SUPER + ALT + W", "Move and resize desktop widgets"/d' "$binds"
  grep -q "Retro Orbit keys" "$binds" || printf '\n-- Retro Orbit keys (added by retro-orbit/omarchy/install-omarchy.sh)\n' >>"$binds"
  while IFS= read -r line; do
    grep -qF "$line" "$binds" || { echo "$line" >>"$binds"; added=1; }
  done <<'LUA'
o.bind("SUPER + ALT + W", "Edit desktop widgets (move and resize; again to finish)", "omarchy-shell orbit-widgets toggle")
o.bind("SUPER + ALT + A", "Exposé overview", "omarchy-shell expose toggle")
o.bind("SUPER + ALT + B", "Next Retro Orbit bar", os.getenv("HOME") .. "/.local/bin/orbit-bar next")
LUA
  (( added )) && hyprctl reload >/dev/null
fi

# Apply the rebuilt theme: a retro-* theme already in use is set again so new colors load,
# keeping its wallpaper (setting the same theme again would move to the next one).
state=$STATE
theme=$(cat "$state/theme.name" 2>/dev/null || true)
if [[ $theme == retro-* ]]; then
  bg=$(basename "$(readlink "$state/background" 2>/dev/null)" 2>/dev/null || true)
  omarchy-theme-set "$theme" >/dev/null 2>&1
  [[ -n $bg && -f $state/theme/backgrounds/$bg ]] && omarchy-theme-bg-set "$state/theme/backgrounds/$bg" >/dev/null 2>&1
else
  omarchy-theme-set retro-orbit >/dev/null 2>&1
fi
# Bar look: the one asked for, else the one already chosen, else sticker
[[ -n ${1:-} || ! -f $HOME/.config/omarchy/orbit-bar-style ]] && echo "$style" >"$HOME/.config/omarchy/orbit-bar-style"
omarchy bar use orbit.bar >/dev/null
# One restart loads the new bar, widgets and plugins: the shell caches QML types it has
# loaded, and Omarchy 4.6.1 leaves a swapped-in bar empty until a restart.
restart_shell
# last, so an install that stopped halfway runs again on the next update
git -C "$here/.." rev-parse HEAD >"$RD/omarchy-installed" 2>/dev/null || true

echo "Done. Themes: Super+Ctrl+T. Next bar: Super+Alt+B. Overview: Super+Alt+A. Edit widgets: Super+Alt+W."
