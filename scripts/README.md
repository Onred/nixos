# Fresh NixOS install

Boot the NixOS installer in UEFI mode with Secure Boot off. Run the install
steps as root from the flake checkout.

## Prepare the disk

Both NVMe drives are the same size. Check the serial and partitions. The
Windows and `data` drive holds the backups. The script erases the selected
whole disk after confirmation and leaves the new filesystems mounted at `/mnt`.

```sh
lsblk -o NAME,SIZE,MODEL,SERIAL,FSTYPE,LABEL
./scripts/prepare-disk.sh /dev/nvme0n1  # Replace with the verified whole disk.
```

Use a LUKS passphrase you can enter in the initrd. If a later step fails,
retry that step with the filesystems still mounted. Running preparation again
would erase the installation.

## Install

Run the installer interactively and set root’s password when prompted.
Then set the desktop account password before rebooting.

```sh
env -u TMPDIR nixos-install --flake .#nixos
nixos-enter --root /mnt -c "passwd onred"
```

After installation, use `passwd` for your own account or `sudo passwd root`
for root. Password changes survive reboots.

Verify the firmware entry before rebooting. With no sbctl keys, GRUB and
kernels are unsigned. Keep Secure Boot off until you restore the enrolled
keys to /var/lib/sbctl and rebuild the bootloader.

## Local AI

Voxtype's Parakeet files download during the Nix build. Strata fetches
its container and Qwen weights on first use. Allow time and disk space
for that download. Listing models at http://127.0.0.1:8082/v1/models
only checks the proxy.
