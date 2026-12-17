# Sourced by install-omarchy.sh, update-omarchy.sh and uninstall-omarchy.sh.
RD=$HOME/.config/retro-orbit
PLUGINS=$HOME/.config/omarchy/plugins
SHELL_JSON=$HOME/.config/omarchy/shell.json
STATE=$HOME/.local/state/omarchy/current

edit_shell_json() {  # edit_shell_json <jq program>: Omarchy's own way, so the running shell doesn't write its old copy back
  ( source omarchy-shell-config && commit "$NORMALIZE | $1" )
}

need_omarchy() {  # on plain Arch these scripts would half-install over that version's own files
  command -v omarchy-theme-set >/dev/null && command -v omarchy-shell >/dev/null && return
  echo "This isn't Omarchy, so nothing was changed. On plain Arch use setup.sh, 'retro-orbit update' and 'retro-orbit uninstall'." >&2
  exit 1
}

restart_shell() {
  omarchy-restart-shell >/dev/null 2>&1 ||   # it refuses while the screen is locked
    echo "The Omarchy shell did not restart. To finish, unlock the screen and run: omarchy restart shell" >&2
  # a screensaver cut off by the restart leaves the mouse pointer hidden; a reload shows it again
  hyprctl reload >/dev/null 2>&1 || true
}

build_plugin() {  # build_plugin <bar|stats|widgets> <folder>: the complete plugin, replacing the folder
  local src w=$2 f n
  src=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
  rm -rf "$w"; mkdir -p "$w"
  if [[ $1 == widgets ]]; then
    # the cards and their data feed, shared with Retro Orbit on plain Arch; the Omarchy service,
    # Theme and manifest replace that version's shell.qml and generated Theme.qml
    cp "$src/../widgets/"*.qml "$src/../widgets/"*.js "$src/../widgets/data.py" "$w/"
    rm -f "$w/shell.qml" "$w/Theme.qml"
    mkdir "$w/sounds"
    cp "$src/../extras/sounds/notification.ogg" "$w/sounds/"   # the notification beep (notify-sound.py)
  fi
  cp -r "$src/$1/." "$w/"
  rm -rf "$w/__pycache__"
  [[ $1 == widgets ]] || return 0
  # Theme is a singleton, which needs a qmldir; a qmldir must then name every type
  {
    echo "singleton Theme 1.0 Theme.qml"
    for f in "$w"/*.qml; do
      n=$(basename "$f" .qml)
      [[ $n == Theme || $n == Service ]] || echo "$n 1.0 $n.qml"
    done
  } >"$w/qmldir"
}
