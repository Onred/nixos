#!/usr/bin/env bash
set -euo pipefail

fail() {
  echo "$1" >&2
  exit 1
}

if (( EUID != 0 )); then
  fail "Run as root from the NixOS live system."
fi

if (( $# > 1 )); then
  fail "Pass one whole disk or omit the argument to choose one."
fi

if (( $# == 0 )); then
  lsblk -o PATH,SIZE,MODEL,SERIAL,TYPE,FSTYPE,LABEL,MOUNTPOINTS
  read -r -p "Enter the whole disk path: " disk
else
  disk=$1
fi

if [[ $disk != /dev/* || ! -b $disk ]]; then
  fail "Expected a block device under /dev."
fi

disk=$(realpath -e "$disk")
lsblk -o PATH,SIZE,MODEL,SERIAL,TYPE,FSTYPE,LABEL,MOUNTPOINTS "$disk"

disk_type=$(lsblk -dnro TYPE "$disk")
if [[ $disk_type != disk ]]; then
  fail "Select a whole disk, not a partition."
fi

mounts=$(lsblk -nro MOUNTPOINTS "$disk")
if [[ -n $mounts ]]; then
  fail "$disk has mounted filesystems or active swap."
fi

if mountpoint -q /mnt; then
  fail "Something is already mounted at /mnt."
fi

if [[ -e /dev/mapper/cryptroot ]]; then
  echo "A disk is already unlocked as cryptroot. Check it with 'cryptsetup status cryptroot'." >&2
  fail "If it's left over from a previous attempt, unmount it and run 'cryptsetup close cryptroot'."
fi

read -r -p "Type ERASE to erase all data on $disk: " answer
if [[ $answer != ERASE ]]; then
  fail "Cancelled."
fi

# Create a 2 GiB EFI system partition and use the remaining space for LUKS.
sgdisk --clear \
  --new=1:0:+2G --typecode=1:ef00 --change-name=1:ESP \
  --new=2:0:0 --typecode=2:8309 --change-name=2:cryptroot \
  "$disk"
udevadm settle

# Linux inserts a 'p' before partition numbers on disks ending in a digit.
if [[ $disk == *[0-9] ]]; then
  esp="${disk}p1"
  encrypted="${disk}p2"
else
  esp="${disk}1"
  encrypted="${disk}2"
fi

mkfs.fat -F 32 "$esp"
cryptsetup luksFormat --type luks2 "$encrypted"
cryptsetup open "$encrypted" cryptroot

# Create the Btrfs subvolumes before mounting them at their final paths.
device=/dev/mapper/cryptroot
options=compress=zstd:1,noatime
mkfs.btrfs -L nixos "$device"
mount --mkdir -o "$options" "$device" /mnt

for name in root nix home swap; do
  btrfs subvolume create "/mnt/$name"
done
umount /mnt

mount -o "subvol=root,$options" "$device" /mnt
for name in nix home swap; do
  mount --mkdir -o "subvol=$name,$options" "$device" "/mnt/$name"
done

mount --mkdir -o umask=0077 "$esp" /mnt/boot
btrfs filesystem mkswapfile --size 64G /mnt/swap/swapfile
findmnt -R /mnt
