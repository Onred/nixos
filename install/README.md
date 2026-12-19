**The disk script erases the entire selected drive.** Both NVMe drives are
the same size. Check the serial number and replace `/dev/nvme0n1` below.
The drive labeled `data` holds the backups.

```sh
lsblk -o NAME,SIZE,MODEL,SERIAL,FSTYPE,LABEL
./install/prepare-disk.sh /dev/nvme0n1
env -u TMPDIR nixos-install --flake .#nixos
nixos-enter --root /mnt -c "passwd onred"
```
