#!/usr/bin/env bash
set -euo pipefail

disk=${1:-}
if [[ $EUID != 0 || $# != 1 || $disk != /dev/* || ! -b $disk ]]; then
  echo "Run as root with one whole disk such as /dev/nvme0n1 or /dev/sda." >&2
  exit 1
fi

disk=$(realpath -e -- "$disk")
lsblk -o NAME,SIZE,MODEL,SERIAL,TYPE,FSTYPE,LABEL,MOUNTPOINTS "$disk"
mounts=$(lsblk -nro MOUNTPOINTS "$disk")
if [[ $(lsblk -dnro TYPE "$disk") != disk || -n $mounts ]] ||
   mountpoint -q /mnt || [[ -e /dev/mapper/cryptroot ]]; then
  echo "Need an unused whole disk, an unmounted /mnt and a free cryptroot name." >&2
  exit 1
fi

read -r -p "Type ERASE to wipe $disk: " answer
[[ $answer == ERASE ]] || exit 1

sgdisk --clear \
  --new=1:0:+2G --typecode=1:ef00 --change-name=1:ESP \
  --new=2:0:0 --typecode=2:8309 --change-name=2:cryptroot "$disk"
udevadm settle

# Linux inserts p before the partition number when the disk name ends in a digit.
part=$disk
if [[ $disk == *[0-9] ]]; then
  part=${disk}p
fi

mkfs.fat -F 32 "${part}1"
cryptsetup luksFormat --type luks2 "${part}2"
cryptsetup open "${part}2" cryptroot

device=/dev/mapper/cryptroot
mkfs.btrfs -L nixos "$device"
mount --mkdir -o compress=zstd:1,noatime "$device" /mnt
for name in root nix home swap; do
  btrfs subvolume create "/mnt/$name"
done
umount /mnt

mount -o subvol=root,compress=zstd:1,noatime "$device" /mnt
for name in nix home swap; do
  mount --mkdir -o "subvol=$name,compress=zstd:1,noatime" "$device" "/mnt/$name"
done
mount --mkdir -o umask=0077 "${part}1" /mnt/boot
btrfs filesystem mkswapfile --size 64G /mnt/swap/swapfile
findmnt -R /mnt
