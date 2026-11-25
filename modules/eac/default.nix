{ pkgs, lib, ... }:
let
  eac = import ./artifacts.nix { inherit pkgs lib; };
  driver = pkgs.linuxPackages_testing.nvidiaPackages.latest;
in {
  # NixOS creates the boot entry and retains the specialised system itself.
  specialisation.eac.configuration = {
    disabledModules = [ ../virtualisation.nix ../gpu-passthrough.nix ];
    system.nixos.tags = [ "eac" ];
    boot.kernelPackages = lib.mkForce (pkgs.linuxPackagesFor eac.kernel);
    boot.kernelPatches = lib.mkForce [ ];
    boot.extraModulePackages = lib.mkForce [ ];
    system.modulesTree = lib.mkForce [ eac.modules ];
    boot.kernelModules = lib.mkForce [ "nvidia" "nvidia_modeset" "nvidia_uvm" "nvidia_drm" ];
    boot.blacklistedKernelModules = [ "kvmfr" "vfio_pci" "vfio" "vfio_iommu_type1" "kvm_amd" "kvm" ];
    boot.kernelParams = [
      "amd_iommu=on"
      "lockdown=integrity"
      "iommu.passthrough=0"
      "module.sig_enforce=1"
      "sysctl.kernel.kexec_load_disabled=1"
    ];
    security.lsm = lib.mkForce [ "landlock" "lockdown" "yama" "integrity" "bpf" ];
    hardware.nvidia.package = driver // { open = eac.nvidia; };
  };

  environment.etc."cachyos-eac/ca.crt".source = eac.certificate;
  environment.etc."cachyos-eac/ca.der".source = eac.certificateDER;
  environment.systemPackages = [ pkgs.sbsigntool pkgs.tpm2-tools ];

  # Keep CachyOS signatures intact; only normal NixOS kernels use our key.
  boot.loader.systemd-boot.extraInstallCommands = lib.mkForce ''
    for loader in /boot/EFI/systemd/systemd-bootx64.efi /boot/EFI/BOOT/BOOTX64.EFI; do
      ${pkgs.coreutils}/bin/install -Dm644 ${eac.bootloader}/systemd-bootx64.efi "$loader"
      ${pkgs.sbsigntool}/bin/sbverify --cert ${eac.certificate} "$loader"
    done
    for entry in /boot/loader/entries/*.conf; do
      while read -r key path rest; do
        if [ "$key" = linux ]; then
          if ! ${pkgs.sbsigntool}/bin/sbverify --cert ${eac.certificate} "/boot$path" >/dev/null 2>&1; then
            ${pkgs.sbctl}/bin/sbctl sign "/boot$path"
          fi
        fi
      done < "$entry"
    done
  '';
}
