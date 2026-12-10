# EAC boot configuration

`default.nix` adds an `eac` NixOS specialisation. NixOS builds its system,
creates the boot-menu entry, and keeps it alongside the normal generation.
Normal mode retains VM/Looking Glass support; EAC mode excludes those modules.

Enable or disable it by uncommenting/commenting `./eac` in `modules/default.nix`.
The flake does not need changing. Normal systemd-boot and owner-key signing
remain in `modules/boot.nix` when this module is disabled.

Build and install from the repository:

```sh
nix build .#nixosConfigurations.nixos.config.system.build.toplevel
sudo nixos-rebuild boot --flake .#nixos
```

Reboot and select the entry labelled `eac`. Use boot, not a runtime switch,
when moving between kernels. There is no separate `nixos-eac` flake output.

## Files

- `default.nix`: EAC settings, specialisation, and bootloader signing.
- `artifacts.nix`: imports the original signed CachyOS kernel, NVIDIA modules,
  and systemd-boot. These cannot be rebuilt locally without losing the trusted
  upstream signatures. Hashes, EFI signatures, and NVIDIA versions are checked.

There are no diagnostic wrappers or custom boot-entry generators.
Nixpkgs's `linux-scripts` extracts the kernel config during the build because
NixOS reads it to set ASLR limits. That generated file lives in the Nix store;
there is no repository snapshot, local extraction script, or config comparison.

## Secure Boot and updates

On a fresh installation, builds download the pinned binaries and certificate;
there is no separate manual certificate download. Installing the bootloader
also requires local sbctl signing keys to exist. Enroll the owner certificate
for normal NixOS kernels and the CachyOS CA for the EAC kernel/bootloader before
booting with Secure Boot enforced. Firmware enrollment is manual.

This is this desktop's configuration: x86-64 UEFI, /boot as the ESP, AMD IOMMU,
and supported NVIDIA open modules. Another machine needs its own hardware/disk
configuration and may need different CPU/GPU settings. TPM2 and the firmware
enforcement settings still matter for the EAC boot path.

The enrolled owner key and CachyOS CA persist in firmware. Rebuilds do not
re-enroll them. The CA is available at /etc/cachyos-eac/ca.der and ca.crt in
both modes. Local sbctl keys are persisted by the impermanence module.

The shared bootloader keeps its CachyOS signature. Normal kernels use your own
key; signed EAC kernels retain their original signatures. Do not independently
run bootctl update or re-sign the CachyOS files.

To update, change `release` and the kernel/NVIDIA archive hashes in
`artifacts.nix`. Kernel version metadata and module paths follow `release`.
The NVIDIA version follows the selected Nixpkgs driver; the build checks the
prebuilt modules against it. Update Nixpkgs too if the new modules need a newer
driver. Bootloader and certificate pins are separate and only need changing
when updating those artifacts. There is no config snapshot to regenerate.

This assumes CachyOS retains its package naming and module-directory layout.
The small declared feature set (EFI boot, 32-bit support, reverse-path filtering)
is trusted rather than extracted. A future upstream packaging change may need
an adjustment; arbitrary future versions cannot be guaranteed in advance.
CachyOS package URLs can disappear when mirrors rotate; retain a store/cache.

To replace this integration with a future native solution, comment out ./eac,
configure the replacement, and rebuild. If the replacement manages signing,
replace the hook in modules/boot.nix too. No firmware reset is required.
Verify the new boot before deleting old generations or backups.

## Validation status

The previous configuration booted on this desktop with NVIDIA 620.73.04,
integrity lockdown, signature enforcement, kexec disabled, and no KVM/VFIO.
The TPM log recorded CachyOS authority and kernel/bootloader measurements.
Actual game acceptance and the EAC userspace service remain unverified.
The new specialisation layout still needs a boot test after installation.

Sources:
- https://wiki.cachyos.org/configuration/easy_anti_cheat/
- https://github.com/CachyOS/linux-cachyos
