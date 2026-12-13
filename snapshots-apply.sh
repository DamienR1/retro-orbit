#!/usr/bin/env bash
# Retro Orbit — system snapshots installer (runs as root via retro-theme --snapshots)
#
#   snapshots-apply.sh apply
#
# Sets up snapper + snap-pac + grub-btrfs on a btrfs root:
#   - a snapshot before and after every pacman install/update (keeps the last 10)
#   - a "snapshots" submenu in GRUB to boot an older system if an update breaks something
#   - snapshots live in a top-level @snapshots subvolume mounted at /.snapshots
# /home and other separate subvolumes are never snapshotted or rolled back.
# Safe to run again: every step that is already done is skipped. fstab, mkinitcpio.conf and the
# kernel presets are backed up once to /var/backups/retro-orbit-snapshots/.
set -euo pipefail

BK=/var/backups/retro-orbit-snapshots
MKCONF=/etc/mkinitcpio.conf
PRESETS=/etc/mkinitcpio.d
SNAP_CFG=/etc/snapper/configs/root

[ "$(id -u)" -eq 0 ] || { echo "Run as root (retro-theme --snapshots does this)."; exit 1; }
[ "${1:-apply}" = apply ] || { echo "usage: snapshots-apply.sh apply"; exit 1; }

# ---- checks: btrfs root mounted from a named subvolume, GRUB present
[ "$(findmnt -no FSTYPE /)" = btrfs ] || { echo "Your / is not btrfs — system snapshots need btrfs. Nothing changed."; exit 1; }
ROOT_SUBVOL="$(findmnt -no OPTIONS / | tr ',' '\n' | sed -n 's/^subvol=//p')"
case "$ROOT_SUBVOL" in ""|/) echo "/ is not mounted from a subvolume (like @) — snapshots need that layout. Nothing changed."; exit 1 ;; esac
command -v grub-mkconfig >/dev/null || { echo "GRUB not found — the snapshot boot menu needs GRUB. Nothing changed."; exit 1; }
ROOT_UUID="$(findmnt -no UUID /)"
# mount options for /.snapshots: same as / minus the subvolume ones
OPTS="$(findmnt -no OPTIONS / | tr ',' '\n' | grep -Ev '^(subvol|subvolid)=' | paste -sd,)"

mkdir -p "$BK"
for f in /etc/fstab "$MKCONF" "$PRESETS"/*.preset; do
  [ -f "$f" ] && [ ! -e "$BK$f" ] && { mkdir -p "$BK$(dirname "$f")"; cp -a "$f" "$BK$f"; }
done

echo "== packages"
pacman -S --needed --noconfirm snapper snap-pac grub-btrfs inotify-tools

echo "== snapper config"
if [ ! -f "$SNAP_CFG" ]; then
  # archinstall's btrfs layout mounts its own @.snapshots there: set it aside for create-config, mount it again below
  mountpoint -q /.snapshots && umount /.snapshots
  [ -e /.snapshots ] && ! mountpoint -q /.snapshots && rmdir /.snapshots 2>/dev/null || true
  snapper -c root create-config /
  # create-config makes an empty /.snapshots subvolume nested inside the root subvolume; a rollback
  # replaces the root subvolume, so swap it for a top-level @snapshots that survives the swap
  btrfs subvolume delete /.snapshots
  mkdir /.snapshots
  sed -i -e 's/^TIMELINE_CREATE=.*/TIMELINE_CREATE="no"/' \
         -e 's/^NUMBER_LIMIT=.*/NUMBER_LIMIT="10"/' \
         -e 's/^NUMBER_LIMIT_IMPORTANT=.*/NUMBER_LIMIT_IMPORTANT="5"/' "$SNAP_CFG"
fi

echo "== @snapshots subvolume + /.snapshots mount"
TOP="$(mktemp -d)"
mount -o subvolid=5 "UUID=$ROOT_UUID" "$TOP"
# (an fstab line for /.snapshots already, e.g. archinstall's @.snapshots: keep using that one)
grep -Eq '^[^#]*[[:space:]]/\.snapshots[[:space:]]' /etc/fstab || [ -d "$TOP/@snapshots" ] || btrfs subvolume create "$TOP/@snapshots"
umount "$TOP"; rmdir "$TOP"
mkdir -p /.snapshots
if ! grep -Eq '^[^#]*[[:space:]]/\.snapshots[[:space:]]' /etc/fstab; then
  printf 'UUID=%s\t/.snapshots\tbtrfs\t%s,subvol=/@snapshots\t0 0\n' "$ROOT_UUID" "$OPTS" >> /etc/fstab
fi
if ! findmnt --verify --tab-file /etc/fstab >/dev/null 2>&1; then
  cp -a "$BK/etc/fstab" /etc/fstab
  echo "fstab check failed — put the original back. Nothing else changed in fstab."; exit 1
fi
systemctl daemon-reload
mountpoint -q /.snapshots || mount /.snapshots
chmod 750 /.snapshots

REBUILD=0
echo "== boot support for read-only snapshots"
# the overlayfs hook is a busybox-initramfs hook; a systemd-based initramfs boots snapshots read-only instead
if grep -Eq '^HOOKS=.*\bsystemd\b' "$MKCONF"; then
  echo "   systemd initramfs: skipping the overlayfs hook (snapshots boot read-only)."
elif ! grep -q 'grub-btrfs-overlayfs' "$MKCONF"; then
  sed -i -E 's/^(HOOKS=\(.*)\)/\1 grub-btrfs-overlayfs)/' "$MKCONF"; REBUILD=1
fi
# grub-btrfs boots a snapshot with a plain kernel + initramfs. Unified kernel images (UKI, used by the
# Retro Orbit boot splash) hold neither, so also build the plain initramfs next to each UKI.
for pr in "$PRESETS"/*.preset; do
  [ -f "$pr" ] || continue
  grep -Eq '^[^#]*default_uki=' "$pr" || continue
  grep -Eq '^[^#]*default_image=' "$pr" && continue
  name="$(basename "$pr" .preset)"
  sed -i "/^[^#]*default_uki=/a default_image=\"/boot/initramfs-$name.img\"" "$pr"; REBUILD=1
done
[ "$REBUILD" = 1 ] && mkinitcpio -P
ls /boot/vmlinuz-* >/dev/null 2>&1 || echo "   No /boot/vmlinuz-* kernel found: the GRUB snapshot menu will be empty. Set ALL_kver in $PRESETS/*.preset and reinstall the kernel."

echo "== services, first snapshot, GRUB menu"
systemctl enable --now snapper-cleanup.timer grub-btrfsd
snapper -c root list --columns description 2>/dev/null | grep -q 'Retro Orbit baseline' \
  || snapper -c root create -d "Retro Orbit baseline"
grub-mkconfig -o /boot/grub/grub.cfg
echo "Snapshots on. List them: sudo snapper -c root list"
