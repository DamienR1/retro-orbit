#!/bin/bash
# Retro Orbit on Omarchy: the nine retro-* themes, the Retro Orbit bar and stats,
# the desktop widgets, and the community plugins that stand in for Retro Orbit's own pieces.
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

echo "Installing the Retro Orbit desktop widgets..."
w=$plugins/orbit.widgets
rm -rf "$w"
mkdir -p "$w" "$HOME/.config/retro-orbit"
# the cards and their data feed, shared with Retro Orbit on plain Arch; the Omarchy service,
# Theme and manifest replace that version's shell.qml and generated Theme.qml
cp "$here/../widgets/"*.qml "$here/../widgets/"*.js "$here/../widgets/data.py" "$w/"
rm -f "$w/shell.qml" "$w/Theme.qml"
cp "$here/widgets/"* "$w/"
mkdir -p "$w/sounds"
cp "$here/../extras/sounds/notification.ogg" "$w/sounds/"   # the notification beep (notify-sound.py)
# Theme is a singleton, which needs a qmldir; a qmldir must then name every type
{
  echo "singleton Theme 1.0 Theme.qml"
  for f in "$w"/*.qml; do
    n=$(basename "$f" .qml)
    [[ $n == Theme || $n == Service ]] || echo "$n 1.0 $n.qml"
  done
} >"$w/qmldir"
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
  fi
done <<'LIST'
expose.window-overview kristofferR/omarchy-expose
silvaio.gamemode silvaio/gamemode-switcher
LIST

# The stats widgets: network speed and disk at the end of the bar's left section, CPU,
# memory and temperature at the start of its right section. Added once; a layout from an
# older install (all five on the right) is moved over. The layout is shared by every bar style.
cfg=$HOME/.config/omarchy/shell.json
if [[ -f $cfg ]]; then
  jq 'def left_stat: .id? == "orbit.stats" and (.stat == "net" or .stat == "disk");
    if [.. | objects | select(.id? == "orbit.stats")] | length == 0 then
      .bar.layout.left = ((.bar.layout.left // []) + [{id: "orbit.stats", stat: "net"}, {id: "orbit.stats", stat: "disk"}])
      | .bar.layout.right = ([{id: "orbit.stats", stat: "cpu"}, {id: "orbit.stats", stat: "mem"},
          {id: "orbit.stats", stat: "temp"}] + (.bar.layout.right // []))
    elif [(.bar.layout.right // [])[] | select(left_stat)] | length > 0 then
      .bar.layout.left = ((.bar.layout.left // []) + [(.bar.layout.right // [])[] | select(left_stat)])
      | .bar.layout.right = [(.bar.layout.right // [])[] | select(left_stat | not)]
    else . end' "$cfg" >"$cfg.tmp" && mv "$cfg.tmp" "$cfg"
fi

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
install -m 755 "$here/orbit-setup" "$HOME/.local/bin/orbit-setup"

# Omarchy hooks: the prompt, orbit-fetch and app theme colors (Discord, Steam, Spotify: app-themes.sh)
# follow theme switches; a plain "Low battery" warning
hooks=$HOME/.config/omarchy/hooks
mkdir -p "$hooks/theme-set.d" "$hooks/battery-low.d"
sed "s|@REPO@|$(cd "$here/.." && pwd)|" "$here/theme-set-hook" >"$hooks/theme-set.d/50-retro-orbit"
chmod 755 "$hooks/theme-set.d/50-retro-orbit"
install -m 755 "$here/battery-low-hook" "$hooks/battery-low.d/50-retro-orbit"

# orbit-fetch: a pixel planet and system info when a terminal opens (github.com/DamienR1/orbit-fetch);
# its installer hooks ~/.bashrc and turns off a plain fastfetch greeting there
if [[ ! -x $HOME/.local/bin/orbit-fetch ]]; then
  echo "Installing orbit-fetch..."
  curl -fsSL https://raw.githubusercontent.com/DamienR1/orbit-fetch/main/setup.sh | bash >/dev/null ||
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
state=$HOME/.local/state/omarchy/current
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
omarchy-restart-shell >/dev/null 2>&1

echo "Done. Themes: Super+Ctrl+T. Next bar: Super+Alt+B. Overview: Super+Alt+A. Edit widgets: Super+Alt+W."
