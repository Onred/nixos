set -euo pipefail

disk=${1:-}
if [[ $EUID != 0 || $# != 1 || $disk != /dev/disk/by-id/* || ! -b $disk ]]; then
  echo "Run as root with one whole disk under /dev/disk/by-id/." >&2
  exit 1
fi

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
  --new=1:0:+2G --typecode=1:ef00 --change-name=1:nixos-boot \
  --new=2:0:0 --typecode=2:8309 --change-name=2:nixos-crypt "$disk"
udevadm settle

mkfs.fat -F 32 "${disk}-part1"
cryptsetup luksFormat --type luks2 "${disk}-part2"
cryptsetup open "${disk}-part2" cryptroot

device=/dev/mapper/cryptroot
mkfs.btrfs -L nixos "$device"
mount --mkdir -o compress=zstd:1,noatime "$device" /mnt
for name in root nix persist home swap; do
  btrfs subvolume create "/mnt/$name"
done
umount /mnt

mount -o subvol=root,compress=zstd:1,noatime "$device" /mnt
for name in nix persist home swap; do
  mount --mkdir -o "subvol=$name,compress=zstd:1,noatime" "$device" "/mnt/$name"
done
mount --mkdir -o umask=0077 "${disk}-part1" /mnt/boot
btrfs filesystem mkswapfile --size 64G /mnt/swap/swapfile
findmnt -R /mnt
