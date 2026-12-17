#!/bin/bash
# Write the bar, stats and desktop widgets as three stand-alone plugin folders, one per GitHub repo
# as Omarchy's plugin page wants (manifest, README, LICENSE and preview in the root).
# They are built from this repo: change things here, never there.
#
#   export-plugins.sh <folder>    writes <folder>/omarchy-orbit-{bar,stats,widgets}
#
# Each folder is made a git repo, with one commit per export that changed something. Nothing is pushed.
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
source "$here/common.sh"
[[ -n ${1:-} ]] || { sed -n '6p' "$0" | sed 's/^# *//'; exit 1; }

# commits carry the same name as this repo's last one
who=(-c "user.name=$(git -C "$here" log -1 --format=%an)" -c "user.email=$(git -C "$here" log -1 --format=%ae)")

for p in bar stats widgets; do
  out=$1/omarchy-orbit-$p
  [[ ! -e $out || -d $out/.git ]] || { echo "$out exists and isn't a git repo. Nothing written." >&2; exit 1; }
  tmp=$(mktemp -d)
  build_plugin "$p" "$tmp/plugin"
  [[ $p != bar ]] || install -m 755 "$here/orbit-bar" "$tmp/plugin/orbit-bar"
  [[ $p != widgets ]] || install -m 755 "$here/orbit-setup" "$tmp/plugin/orbit-setup"
  for f in manifest.json README.md LICENSE preview.png; do
    [[ -f $tmp/plugin/$f ]] || { echo "omarchy/$p has no $f" >&2; rm -rf "$tmp"; exit 1; }
  done
  [[ -d $out/.git ]] || git init -q -b main "$out"
  find "$out" -mindepth 1 -maxdepth 1 ! -name .git -exec rm -rf {} +
  cp -r "$tmp/plugin/." "$out/"
  rm -rf "$tmp"
  git -C "$out" add -A
  git -C "$out" diff --cached --quiet || git -C "$out" "${who[@]}" commit -q -m "Export from retro-orbit $(git -C "$here" rev-parse --short HEAD)"
  echo "$out"
done
