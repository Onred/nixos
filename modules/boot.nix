{ config, pkgs, lib, ... }:

let
  esp = config.boot.loader.efi.efiSysMountPoint;
  grubId = config.system.nixos.distroName + lib.replaceStrings [ "/" ] [ "-" ] esp;
in
{
  boot.kernelParams = [ "iommu.passthrough=0" ];

  boot.loader = {
    grub = {
      enable = true;
      devices = lib.mkForce [ "nodev" ];
      efiSupport = lib.mkDefault true;
      copyKernels = true;
      configurationLimit = 6;
      extraInstallCommands = lib.mkDefault ''
        for kernel in ${lib.escapeShellArg esp}/kernels/*-bzImage; do
          [ -f "$kernel" ] || continue
          ${pkgs.sbctl}/bin/sbctl sign "$kernel"
        done
        ${pkgs.sbctl}/bin/sbctl sign ${lib.escapeShellArg "${esp}/EFI/${grubId}/grubx64.efi"}
      '';
    };
    timeout = 8;
    efi.canTouchEfiVariables = true;
  };
}
