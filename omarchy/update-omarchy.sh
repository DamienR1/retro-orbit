#!/bin/bash
# Retro Orbit on Omarchy: pull the newest version into this repo copy and install it.
# Your theme, bar style, card layout and settings stay. If nothing is new and the last install
# finished, it does nothing. Omarchy's own packages: omarchy update.
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$here/.." && pwd)
source "$here/common.sh"
need_omarchy

main() {  # a function, so bash has read all of it before git replaces this file
  if [[ -n $(git -C "$repo" status --porcelain --untracked-files=no) ]]; then
    echo "$repo has changes of its own, so it wasn't updated. See them: git -C $repo status" >&2; return 1
  fi
  git -C "$repo" pull --ff-only --quiet || { echo "Couldn't update $repo. Nothing was installed." >&2; return 1; }
  if [[ $(git -C "$repo" rev-parse HEAD) == "$(cat "$RD/omarchy-installed" 2>/dev/null)" ]]; then
    echo "Retro Orbit is up to date."; return 0
  fi
  "$here/install-omarchy.sh"
}
main "$@"
exit
