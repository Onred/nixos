**The disk script erases the entire selected drive.** Both NVMe drives are
the same size. Check the serial number and replace `/dev/nvme0n1` below.
The drive labeled `data` holds the backups.

```sh
lsblk -o NAME,SIZE,MODEL,SERIAL,FSTYPE,LABEL
./install/prepare-disk.sh /dev/nvme0n1
nix shell nixpkgs#sbctl -c sbctl create-keys
mkdir -p /mnt/var/lib
cp -a /var/lib/sbctl /mnt/var/lib/
env -u TMPDIR nixos-install --flake .#nixos
nixos-enter --root /mnt -c "passwd onred"
```
