# OGC EAC boot with Looking Glass

The `ogc-eac` NixOS specialisation uses Universal Blue’s OGC kernel, its
prebuilt `kvmfr` and NVIDIA open modules, and matching NVIDIA userspace.
It inherits the desktop’s libvirt, KVM, Looking Glass and `/dev/kvmfr0`
configuration. Fedora’s signed shim and GRUB load the OGC kernel from the
ESP. The same GRUB menu also serves normal NixOS and its rollback generations.
NixOS generates the menu using `boot.loader.grub`. Use
`boot.loader.grub.extraEntries` for custom GRUB entries.

`modules/default.nix` imports `./eac-ogc`. The old CachyOS configuration
for systemd-boot is kept at `modules/eac`.

## First boot

Build and install from the repository. The signed EFI binaries go under
`/boot/EFI/nixos-grub`, and NixOS writes the shared menu to
`/boot/grub/grub.cfg`. It signs the normal kernels with the existing
`sbctl` key. The previous firmware entry is available for the first boot test.

```sh
nix build .#nixosConfigurations.nixos.config.system.build.toplevel --no-link
sudo nixos-rebuild boot --flake .#nixos
```

Keep Secure Boot, TPM 2.0, AMD SVM and the IOMMU enabled. Fedora’s shim needs
the Microsoft UEFI CA in firmware `db`. The existing owner and CachyOS keys
can stay in `db`. Enroll the Universal Blue certificate through shim’s MOK
manager so the OGC kernel can also trust the signed modules.

```sh
env XDG_CACHE_HOME=/tmp/nix-cache nix shell --inputs-from . nixpkgs#mokutil nixpkgs#efibootmgr
findmnt -no SOURCE /boot
sudo "$(command -v mokutil)" --test-key /boot/EFI/nixos-grub/ublue.der
```

If the key is absent, queue enrollment with the following command. Choose a
one-time password for MokManager.

```sh
sudo "$(command -v mokutil)" --import /boot/EFI/nixos-grub/ublue.der
```

Add the firmware entry once. The example uses this desktop’s ESP at
`/dev/nvme0n1p1`. Use the disk and partition reported by `findmnt`. The entry
is created outside the regular boot order. Use the reported four-digit
`Boot####` number for `--bootnext` to try GRUB once.

```sh
sudo "$(command -v efibootmgr)" --create-only --disk /dev/nvme0n1 --part 1 \
  --label 'NixOS GRUB' --loader '\EFI\nixos-grub\shimx64.efi'
sudo "$(command -v efibootmgr)" --bootnext XXXX
```

Reboot and complete **Enroll MOK** if prompted. If that sends you through
the previous boot entry, set `--bootnext` again. Test both the normal
NixOS entry and **NixOS - OGC EAC** from the same GRUB menu. After both
boot, put the GRUB entry first in the firmware boot order and retain the
previous entry for recovery. With `efibootmgr --bootorder`, list the
GRUB entry first followed by the existing entries in their current order.

## Verify on the OGC boot

```sh
uname -r
cat /proc/cmdline
cat /sys/kernel/security/lockdown
ls -l /dev/kvm /dev/kvmfr0
lsmod | rg '^(kvm_amd|kvmfr|nvidia)'
nvidia-smi
```

Start the existing Looking Glass VM and exercise its display. To test Fortnite,
open the Epic AppImage with the OGC entry's AppImage runner:

```sh
appimage-run "$HOME/AppImages/epic_games_launcher.appimage"
```

Accept Epic's Easy Anti-Cheat installation prompt on the first protected launch
after each root reset, then play a match on the host.

## Updating

In `artifacts.nix`, set `release` to the full OGC kernel release and replace
the two OCI layer digests with the matching x86_64 `akmods-extra` and
`akmods-nvidia-open` layers. The build finds the module RPMs in those layers.

If the NVIDIA module version changes, update `nvidiaVersion`. An exact match
on a listed nixpkgs driver branch supplies userspace automatically. If none
matches, update the fallback version guard and its two source hashes.
Shim, GRUB and certificate pins have their own update cycle.

Run the build and boot-install commands under **First boot**, then test
Looking Glass and Fortnite under **Verify on the OGC boot**. Reuse the
enrolled MOK while Universal Blue uses the same signing key.

- [Bazzite release](https://github.com/ublue-os/bazzite/releases/tag/45.20261207)
- [Universal Blue kernel and kmods](https://github.com/ublue-os/akmods)
- [Epic EAC Linux v2 requirements](https://onlineservices.epicgames.com/news/introducing-easy-anti-cheat-linux-v2)
