# Install

Boot the NixOS USB in UEFI mode with Secure Boot off and TPM 2.0 enabled.
Connect to the internet and run this from the repository root.

```sh
sudo ./install/install.sh
```

Choose a disk when prompted or pass its path as the first argument.
**The installer erases the entire disk. Check the serial number before typing `ERASE`.**

Set the disk passphrase and the passwords for `root` and `onred` when prompted.
Keep the disk passphrase somewhere safe in case automatic unlocking fails.

## Secure Boot

1. Remove the USB and boot the installed system once with Secure Boot off.
2. Reboot into UEFI settings and look for a Secure Boot option such as
   **Reset to Setup Mode**. You may need to select **Custom** first.
   Entering Setup Mode can remove existing Secure Boot keys. Leave the TPM alone.
3. Boot NixOS and run `sudo sbctl status`. Once **Setup Mode** is enabled,
   enroll the keys the installer created along with Microsoft's keys.

   ```sh
   sudo sbctl enroll-keys --microsoft
   ```

4. Reboot into UEFI settings and enable Secure Boot. If the firmware offers
   security presets, choose one that blocks unsigned bootloaders, such as
   **Maximum Security**.
5. Boot NixOS and confirm `sudo sbctl status` shows Secure Boot enabled
   and Setup Mode disabled.

## TPM unlock

Run this once to let the TPM unlock the disk without a PIN.
Enter the disk passphrase when prompted.

```sh
sudo systemd-cryptenroll --tpm2-device=auto --tpm2-with-pin=no \
  --tpm2-pcrlock=/var/lib/systemd/pcrlock.json /dev/disk/by-partlabel/cryptroot
```

Reboot to check that the system reaches the desktop without a password prompt.

## Backups

Create `/var/lib/restic/password` containing your backup password. If starting
fresh, move any existing `/mnt/data/backups/restic` repository aside first.
A new repository will be created automatically.

## Documentation

See [UniFi setup](docs/unifi.md) for routing and remote wake.
