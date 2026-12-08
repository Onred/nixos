{
  config,
  pkgs,
  lib,
  username,
  ...
}:
let
  ogc = import ./artifacts.nix { inherit pkgs lib; };
  esp = lib.escapeShellArg config.boot.loader.efi.efiSysMountPoint;
  grubConfig = pkgs.writeText "nixos-grub.cfg" ''
    set prefix=($root)/grub
    configfile $prefix/grub.cfg
  '';
in
{
  # Epic can re-download Proton. Keep its Wine prefixes and launcher settings.
  services.restic.backups.desktop.exclude = [
    "/home/${username}/.local/share/com.epicgames.eglv2/compat/runtime"
    "/home/${username}/.local/share/com.epicgames.eglv2/cache"
    "/home/${username}/.local/share/com.epicgames.eglv2/CacheStorage"
    "/home/${username}/.local/share/com.epicgames.eglv2/WebKitCache"
  ];

  boot.loader.grub = {
    # Use the NixOS menu generator with Fedora's signed EFI binaries.
    efiSupport = false;
    splashImage = null;
    extraFiles = {
      "EFI/nixos-grub/shimx64.efi" = "${ogc.bootloader}/shimx64.efi";
      "EFI/nixos-grub/grubx64.efi" = "${ogc.bootloader}/grubx64.efi";
      "EFI/nixos-grub/mmx64.efi" = "${ogc.bootloader}/mmx64.efi";
      "EFI/nixos-grub/grub.cfg" = grubConfig;
      "EFI/nixos-grub/ublue.der" = ogc.certificate;
    };
    extraInstallCommands = ''
      ${pkgs.grub2}/bin/grub-script-check ${esp}/grub/grub.cfg
      for kernel in ${esp}/kernels/*-bzImage; do
        [ -f "$kernel" ] || continue
        case "$kernel" in
          *-linux-ogc-*-bzImage)
            ${pkgs.sbsigntool}/bin/sbverify --cert ${ogc.certificatePEM} "$kernel"
            ;;
          *-linux-cachyos-eac-*-bzImage)
            # An older generation still has its original vendor signature.
            ;;
          *)
            ${pkgs.sbctl}/bin/sbctl sign "$kernel"
            ;;
        esac
      done
    '';
  };

  specialisation.ogc-eac.configuration = {
    boot.loader.grub.configurationName = "OGC EAC";
    boot.kernelPackages = lib.mkForce (pkgs.linuxPackagesFor ogc.kernel);
    boot.extraModulePackages = lib.mkForce [ ];
    # Fedora omits these two modules. Its generic xHCI driver handles this host.
    boot.initrd.availableKernelModules = {
      pcips2 = lib.mkForce false;
      xhci_pci_prom21 = lib.mkForce false;
    };
    boot.kernelParams = [
      "lockdown=integrity"
      "module.sig_enforce=1"
      # Fortnite checks for this argument on AMD as well.
      "intel_iommu=on"
      "sysctl.kernel.kexec_load_disabled=1"
    ];
    security.lsm = lib.mkForce [
      "landlock"
      "lockdown"
      "yama"
      "integrity"
      "bpf"
    ];
    hardware.nvidia.package = ogc.driver;

    # Epic's bundled Proton needs Python to start and GnuTLS for HTTPS.
    programs.appimage.package = pkgs.appimage-run.override {
      extraPkgs = p: [
        p.python3
        p.gnutls.out
      ];
    };
    # Epic's native installer creates the service and enables its socket.
    systemd.tmpfiles.rules = [
      "d /usr/lib/systemd/system 0755 root root -"
      "d /usr/local/bin 0755 root root -"
    ];
  };
}
