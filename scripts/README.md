# Fresh NixOS install

Boot the NixOS installer in UEFI mode. Run these commands as root from the
flake checkout. Have a copy of the existing `sbctl` keys available separately.

## Prepare the disk

Both NVMe drives are the same size. Check the serial and partitions. The
Windows and `data` drive holds the backups. The script erases the selected
whole disk after confirmation and leaves the new filesystems mounted at `/mnt`.

```sh
lsblk -o NAME,SIZE,MODEL,SERIAL,FSTYPE,LABEL
ls -l /dev/disk/by-id/
nix --extra-experimental-features 'nix-command flakes' run .#prepare-disk -- /dev/disk/by-id/REPLACE_ME
```

Use a LUKS passphrase you can enter in the initrd. If a later step fails,
retry that step with the filesystems still mounted. Running preparation again
would erase the installation.

## Install

Restore the previously enrolled `sbctl` directory to
`/mnt/persist/var/lib/sbctl` first. The GRUB install hook needs access to
the keys before the first boot establishes the persistence mounts.

```sh
mount --mkdir --bind /mnt/persist/var/lib/sbctl /mnt/var/lib/sbctl
env -u TMPDIR nixos-install --flake .#nixos --no-root-password
```

The installer builds into the target store at `/mnt/nix` and defaults to
temporary space under `/mnt` when `TMPDIR` is unset.

## Set passwords before rebooting

Root resets on boot and NixOS manages both accounts. Store the hashes on
the encrypted persistent volume. Skip the second prompt if you restored
`onred-password-hash` from backup.

```sh
install -d -m 0700 /mnt/persist/secrets
(umask 077 && mkpasswd -m yescrypt > /mnt/persist/secrets/root-password-hash)
(umask 077 && mkpasswd -m yescrypt > /mnt/persist/secrets/onred-password-hash)
```

Before reboot, follow the [shim and firmware entry instructions](../modules/eac-ogc/README.md#first-boot).
From the installer use `/mnt/boot` for the ESP. A new partition table gives
the ESP a new partition GUID, so verify the firmware entry even on the same drive.
