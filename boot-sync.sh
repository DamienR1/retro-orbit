#!/usr/bin/env bash
# Retro Orbit — boot screen sync (runs as root from retro-orbit-boot.service).
#
# Triggered when you switch themes: reads the theme *name* you picked from
# /var/lib/retro-orbit/boot-request, checks it against the root-owned copy of the themes in
# /usr/local/share/retro-orbit, and applies that theme to the boot pieces you chose (GRUB menu,
# Plymouth splash, boot logo).
# Nothing you can write is ever run — only a theme name is read, and only a known one is used.
set -uo pipefail

SHARE=/usr/local/share/retro-orbit
REQ=/var/lib/retro-orbit/boot-request
STATE=/var/lib/retro-orbit-boot
mkdir -p "$STATE"; chmod 755 "$STATE"

render() {  # render <template> <out>, using the palette variables already loaded
  local tpl="$1" out="$2" script="" k
  for k in $(grep -o '{{[A-Z_0-9]*}}' "$tpl" | tr -d '{}' | sort -u); do
    script+="s|{{${k}}}|${!k:-}|g;"
  done
  sed "$script" "$tpl" > "$out"
}

# loop so a theme picked while a rebuild is running still gets applied
for _ in 1 2 3 4 5; do
  read -r want design _ < <(head -n1 "$REQ" 2>/dev/null)   # "<theme> <design>", each checked below
  want="$(printf '%s' "${want:-}" | tr -cd 'a-z-')"; design="$(printf '%s' "${design:-}" | tr -cd 'a-z-')"
  [ -n "$want" ] && [ -f "$SHARE/themes/$want.palette" ] || exit 0
  base="$SHARE"; [ -n "$design" ] && [ -d "$SHARE/design/$design/boot" ] && base="$SHARE/design/$design"
  [ "$want $design" = "$(cat "$STATE/current" 2>/dev/null)" ] && exit 0

  echo "Applying boot screens for: $want (was: $(cat "$STATE/current" 2>/dev/null || echo none))"
  if (
       set -a
       # shellcheck source=/dev/null
       . "$SHARE/themes/$want.palette"
       set +a
       render "$base/templates/grub-theme.txt" "$STATE/grub-theme.txt"
       bash "$SHARE/boot-apply.sh" apply "$base" "$FILE" "$STATE/grub-theme.txt" \
         "$(tr -cd 'a-z,' < "$SHARE/parts" 2>/dev/null || echo grub,splash,logo)"
     ); then
    echo "$want $design" > "$STATE/current"
  else
    echo "Boot screen update failed for $want (see: journalctl -u retro-orbit-boot)" >&2
    exit 1
  fi
done
exit 0
