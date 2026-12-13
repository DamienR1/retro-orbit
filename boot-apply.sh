#!/usr/bin/env bash
# Retro Orbit — boot screen installer (runs as root via retro-theme --boot / --restore-boot)
#
#   boot-apply.sh apply   <retro_dir> <File> <grub-theme.txt> [parts]
#       parts: comma list of grub (boot menu), splash (Plymouth animation), logo (badge instead of
#       the Arch logo in the kernel image); default all three. "grub-only" = quick GRUB art refresh.
#   boot-apply.sh restore <retro_dir>
#   boot-apply.sh install-sync <retro_dir> <user> <theme>   (auto-update on theme switches)
#
# Made for: GRUB + mkinitcpio unified kernel images (systemd-stub), kernel options in
# /etc/kernel/cmdline. Every file it changes is backed up once to /var/backups/retro-orbit-boot/.
set -euo pipefail

BK=/var/backups/retro-orbit-boot
GRUB_CFG=/boot/grub/grub.cfg
GRUB_DEF=/etc/default/grub
GRUB_THEME_DIR=/boot/grub/themes/retro-orbit
PLY_DIR=/usr/share/plymouth/themes/retro-orbit
MKCONF=/etc/mkinitcpio.conf
CMDLINE=/etc/kernel/cmdline
UKI=/boot/EFI/Linux/arch-linux.efi
PRESETS=/etc/mkinitcpio.d
SPLASH=/usr/local/share/retro-orbit-splash/splash.bmp   # shown by the kernel image before Plymouth
# The safety copy must NOT live in /boot/EFI/Linux: GRUB's 15_uki lists every image there as
# its own boot entry and can boot the old copy instead of the new one.
UKI_SAFE=/boot/retro-orbit-backup/arch-linux-pre-retro.efi
UKI_SAFE_OLD=/boot/EFI/Linux/arch-linux-pre-retro.efi

say() { printf ':: %s\n' "$*"; }
die() { printf '!! %s\n' "$*" >&2; exit 1; }

save_once() {  # keep the very first original of each file
  local f="$1"
  [ -e "$f" ] || return 0
  mkdir -p "$BK$(dirname "$f")"
  [ -e "$BK$f" ] || cp -a "$f" "$BK$f"
}

rebuild_initramfs() {
  say "Rebuilding the kernel images (mkinitcpio -P) — this takes a minute"
  mkinitcpio -P
}

grub_font() {  # grub_font <size> <out.pf2> → prints the font's GRUB name
  local size="$1" out="$2" ttf
  ttf="$(fc-match -f '%{file}' 'JetBrainsMono Nerd Font:style=Bold' 2>/dev/null || true)"
  [ -f "$ttf" ] || ttf="$(fc-match -f '%{file}' 'DejaVu Sans Mono:style=Bold' 2>/dev/null || true)"
  [ -f "$ttf" ] || return 1
  grub-mkfont -s "$size" -n "RetroOrbit" -o "$out" "$ttf" >/dev/null 2>&1 || return 1
  LC_ALL=C grep -ao 'RetroOrbit[ A-Za-z]* [0-9][0-9]*' "$out" | head -n1
}

set_grub_var() {  # set_grub_var KEY VALUE  (uncomments/replaces or appends in /etc/default/grub)
  local k="$1" v="$2"
  if grep -Eq "^#?[[:space:]]*$k=" "$GRUB_DEF"; then
    sed -i -E "s|^#?[[:space:]]*$k=.*|$k=\"$v\"|" "$GRUB_DEF"
  else
    printf '%s="%s"\n' "$k" "$v" >> "$GRUB_DEF"
  fi
}

apply_grub() {
  local retro="$1" file="$2" theme_txt="$3" title item small
  [ -f "$GRUB_CFG" ] && [ -f "$GRUB_DEF" ] || die "GRUB config not found ($GRUB_CFG / $GRUB_DEF)"
  command -v grub-mkconfig >/dev/null || die "grub-mkconfig not found"
  save_once "$GRUB_DEF"; save_once "$GRUB_CFG"

  mkdir -p "$GRUB_THEME_DIR"
  cp -f "$retro/boot/grub/$file/"*.png "$GRUB_THEME_DIR/"
  title="$(grub_font 28 "$GRUB_THEME_DIR/title.pf2" || true)"
  item="$(grub_font 22 "$GRUB_THEME_DIR/item.pf2" || true)"
  small="$(grub_font 16 "$GRUB_THEME_DIR/small.pf2" || true)"
  sed -e "s|@TITLE_FONT@|${title:-Unknown Regular 16}|; s|@ITEM_FONT@|${item:-Unknown Regular 16}|g; s|@SMALL_FONT@|${small:-Unknown Regular 16}|" \
      "$theme_txt" > "$GRUB_THEME_DIR/theme.txt"
  [ -n "$item" ] || say "Couldn't make GRUB fonts; the menu will use GRUB's built-in font"

  if [ "${4:-}" = "grub-only" ] && grep -q "^GRUB_THEME=\"$GRUB_THEME_DIR/theme.txt\"" "$GRUB_DEF"; then
    say "GRUB theme artwork updated"
    return 0
  fi
  set_grub_var GRUB_THEME "$GRUB_THEME_DIR/theme.txt"
  # a graphical theme can't show on a text-only GRUB terminal
  sed -i -E 's|^(GRUB_TERMINAL_OUTPUT=["]?console["]?)|#\1  # disabled by Retro Orbit (themes need gfxterm)|' "$GRUB_DEF"
  # "splash" in case GRUB boots the kernel directly rather than the bundled image
  if [ "${5:-}" = with-splash ] && ! grep -Eq '^GRUB_CMDLINE_LINUX_DEFAULT=.*\bsplash\b' "$GRUB_DEF"; then
    sed -i -E 's|^(GRUB_CMDLINE_LINUX_DEFAULT="[^"]*)"|\1 splash"|' "$GRUB_DEF"
  fi
  say "Regenerating GRUB config"
  grub-mkconfig -o "$GRUB_CFG"
}

apply_plymouth() {
  local retro="$1" file="$2"
  [ -f "$MKCONF" ] || die "$MKCONF not found"
  if ! command -v plymouth-set-default-theme >/dev/null; then
    say "Installing plymouth"
    pacman -S --needed --noconfirm plymouth
  fi
  save_once "$MKCONF"; save_once "$CMDLINE"
  if [ -f "$UKI_SAFE_OLD" ]; then  # move a copy left in the scanned folder by an earlier version
    mkdir -p "$(dirname "$UKI_SAFE")"
    if [ -f "$UKI_SAFE" ]; then rm -f "$UKI_SAFE_OLD"; else mv -f "$UKI_SAFE_OLD" "$UKI_SAFE"; fi
    say "Moved the safety kernel copy out of GRUB's boot list (to $(dirname "$UKI_SAFE"))"
  fi
  if [ -f "$UKI" ] && [ ! -f "$UKI_SAFE" ]; then
    local need free
    need=$(( $(stat -c %s "$UKI") / 1024 + 20480 ))
    free=$(df -Pk "$(dirname "$UKI")" | awk 'NR==2 {print $4}')
    if [ "$free" -gt "$need" ]; then
      mkdir -p "$(dirname "$UKI_SAFE")"
      cp -a "$UKI" "$UKI_SAFE"
      say "Saved your current kernel image as $(basename "$UKI_SAFE")"
    else
      say "Not enough space on the boot partition for an extra kernel image copy — skipping that safety copy"
    fi
  fi

  mkdir -p "$PLY_DIR"
  cp -f "$retro/boot/plymouth/retro-orbit.plymouth" "$retro/boot/plymouth/retro-orbit.script" "$PLY_DIR/"
  cp -f "$retro/boot/plymouth/$file/"*.png "$PLY_DIR/"
  plymouth-set-default-theme retro-orbit

  local changed=0
  if ! grep -Eq '^HOOKS=\(.*\bplymouth\b' "$MKCONF"; then
    sed -i -E 's/^(HOOKS=\(base (systemd|udev))/\1 plymouth/' "$MKCONF"
    grep -Eq '^HOOKS=\(.*\bplymouth\b' "$MKCONF" || die "Couldn't add plymouth to HOOKS in $MKCONF — left unchanged"
    changed=1
  fi
  if [ -f "$CMDLINE" ] && ! grep -qw splash "$CMDLINE"; then
    if grep -qw quiet "$CMDLINE"; then add="splash"; else add="quiet splash"; fi
    sed -i -E "1s/[[:space:]]*\$/ $add/" "$CMDLINE"
    changed=1
  fi

}

apply_logo() {  # the badge instead of the Arch logo, shown by the kernel image before Plymouth
  local retro="$1" file="$2" pr found=0
  [ -f "$retro/boot/plymouth/$file/splash.bmp" ] || { say "No boot logo for $file — skipping"; return 0; }
  mkdir -p "$(dirname "$SPLASH")"
  install -m 644 "$retro/boot/plymouth/$file/splash.bmp" "$SPLASH"
  for pr in "$PRESETS"/*.preset; do
    [ -f "$pr" ] || continue
    grep -Eq '^[^#]*--splash' "$pr" || continue
    found=1
    if ! grep -q "$SPLASH" "$pr"; then
      save_once "$pr"
      sed -i -E "/^[^#]*--splash/ s#--splash(=|[[:space:]]+)[^\"'[:space:]]+#--splash=$SPLASH#g" "$pr"
      say "Boot logo: $(basename "$pr") now shows the Retro Orbit badge instead of the Arch logo"
    fi
  done
  [ "$found" = 1 ] || say "Your kernel images don't show a logo (no --splash in $PRESETS) — nothing to change"
}

rebuild_or_undo() {  # rebuild the kernel images; on failure put the originals back
  if ! rebuild_initramfs; then
    say "Kernel image rebuild failed — putting your original settings back"
    local f
    for f in "$MKCONF" "$CMDLINE" "$BK$PRESETS"/*.preset; do
      f="${f#$BK}"; [ -e "$BK$f" ] && cp -a "$BK$f" "$f"
    done
    rebuild_initramfs || true
    die "Boot splash/logo not installed. Your previous setup was restored."
  fi
}

has_logo_option() { grep -Eqs '^[^#]*--splash' "$PRESETS"/*.preset; }

SHARE=/usr/local/share/retro-orbit
LIBDIR=/usr/local/lib/retro-orbit
UNITS=/etc/systemd/system

install_sync() {  # root-owned copies + a path watcher, so theme switches update the boot screens
  local retro="$1" user="$2" theme="$3" parts="${4:-grub,splash,logo}" design
  design="$(tr -cd 'a-z-' < "$retro/design" 2>/dev/null)"; [ -n "$design" ] || design=new-age
  id "$user" >/dev/null 2>&1 || die "Unknown user: $user"
  rm -rf "$SHARE"; mkdir -p "$SHARE/templates" "$LIBDIR"
  cp -r "$retro/themes" "$retro/boot" "$SHARE/"
  cp -f "$retro/templates/grub-theme.txt" "$SHARE/templates/"
  cp -f "$retro/boot-apply.sh" "$SHARE/boot-apply.sh"
  echo "$parts" | tr -cd 'a-z,' > "$SHARE/parts"   # which boot pieces you chose
  # both designs' boot files, so a design switch only writes the request (no sudo, no foreground rebuild)
  local src; src="$(getent passwd "$user" | cut -d: -f6)/.local/share/retro-orbit"
  if [ -d "$src/boot" ] && [ -d "$src/variants/retro/boot" ]; then
    mkdir -p "$SHARE/design/new-age/templates" "$SHARE/design/retro/templates"
    cp -r "$src/boot" "$SHARE/design/new-age/"; cp -f "$src/templates/grub-theme.txt" "$SHARE/design/new-age/templates/"
    cp -r "$src/boot" "$SHARE/design/retro/"; cp -r "$src/variants/retro/boot/." "$SHARE/design/retro/boot/"
    cp -f "$src/variants/retro/templates/grub-theme.txt" "$SHARE/design/retro/templates/" 2>/dev/null \
      || cp -f "$src/templates/grub-theme.txt" "$SHARE/design/retro/templates/"
  fi
  install -m 755 "$retro/boot-sync.sh" "$LIBDIR/boot-sync.sh"
  chown -R root:root "$SHARE" "$LIBDIR"; chmod -R go-w "$SHARE" "$LIBDIR"
  install -m 644 "$retro/systemd/retro-orbit-boot.path" "$UNITS/retro-orbit-boot.path"
  install -m 644 "$retro/systemd/retro-orbit-boot.service" "$UNITS/retro-orbit-boot.service"
  # the one file you write: just the theme name
  mkdir -p /var/lib/retro-orbit /var/lib/retro-orbit-boot
  chown "$user": /var/lib/retro-orbit; chmod 755 /var/lib/retro-orbit
  echo "$theme $design" > /var/lib/retro-orbit-boot/current
  echo "$theme $design" > /var/lib/retro-orbit/boot-request; chown "$user": /var/lib/retro-orbit/boot-request
  systemctl daemon-reload
  systemctl enable --now retro-orbit-boot.path
  systemctl enable retro-orbit-boot.service   # also catches up at startup
  say "Boot screens will now follow your theme switches automatically"
}

remove_sync() {
  systemctl disable --now retro-orbit-boot.path >/dev/null 2>&1 || true
  rm -f "$UNITS/retro-orbit-boot.path" "$UNITS/retro-orbit-boot.service"
  systemctl daemon-reload >/dev/null 2>&1 || true
  rm -rf "$SHARE" "$LIBDIR" /var/lib/retro-orbit-boot /var/lib/retro-orbit/boot-request
}

restore() {
  local retro="$1"
  [ -d "$BK" ] || die "No Retro Orbit boot backup found"
  remove_sync
  for f in "$GRUB_DEF" "$MKCONF" "$CMDLINE" "$BK$PRESETS"/*.preset; do
    f="${f#$BK}"
    [ -e "$BK$f" ] && cp -a "$BK$f" "$f" && say "Restored $f"
  done
  rm -rf "$(dirname "$SPLASH")"
  rebuild_initramfs
  command -v grub-mkconfig >/dev/null && grub-mkconfig -o "$GRUB_CFG"
  rm -rf "$GRUB_THEME_DIR"
  say "Original boot screens restored (the plymouth package stays installed; your safety kernel copy stays in $(dirname "$UKI_SAFE"))"
}

[ "$(id -u)" -eq 0 ] || die "Run through: retro-theme --boot"

# Only one boot-screen change at a time (a second one waits instead of interrupting a rebuild).
mkdir -p /run/lock
exec 9>/run/lock/retro-orbit-boot.lock
if ! flock -n 9; then
  say "Another boot-screen update is running — waiting for it to finish"
  flock 9
fi
case "${1:-}" in
  apply)
    retro="$2"; file="$3"; theme_txt="$4"; parts="${5:-grub,splash,logo}"
    if [ "$parts" = "grub-only" ]; then
      apply_grub "$retro" "$file" "$theme_txt" grub-only
      exit 0
    fi
    want() { case ",$parts," in *",$1,"*) return 0 ;; *) return 1 ;; esac; }
    want splash && apply_plymouth "$retro" "$file"
    want logo && apply_logo "$retro" "$file"
    if want splash || want logo; then rebuild_or_undo; fi
    if want grub; then
      if want splash; then apply_grub "$retro" "$file" "$theme_txt" "" with-splash
      else apply_grub "$retro" "$file" "$theme_txt"; fi
    fi
    say "Boot screens ($parts) set to $file. You'll see them at the next reboot."
    ;;
  has-logo) has_logo_option ;;
  restore) restore "$2" ;;
  install-sync) install_sync "$2" "$3" "$4" "${5:-}" ;;
  *) die "usage: boot-apply.sh apply|restore|install-sync|has-logo ..." ;;
esac
