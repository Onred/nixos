{
  fullName,
  hostName,
  lib,
  pkgs,
  username,
  ...
}:

{
  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];
  nixpkgs.config.allowUnfree = true;

  networking = {
    hostName = hostName;
    networkmanager = {
      enable = true;
      # Supports the imperatively imported OpenVPN connection; no declarative VPN config here.
      plugins = [ pkgs.networkmanager-openvpn ];
    };
  };

  hardware.bluetooth.enable = true;
  hardware.graphics.enable = true;

  time.timeZone = "Asia/Tokyo";
  i18n.defaultLocale = "en_US.UTF-8";

  users = {
    mutableUsers = false;
    users.${username} = {
      isNormalUser = true;
      description = fullName;
      hashedPasswordFile = lib.mkDefault "/persist/secrets/${username}-password-hash";
      extraGroups = [
        "networkmanager"
        "wheel"
      ];
    };
  };

  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  services.printing.enable = true;

  environment.persistence."/persist".directories = [
    "/var/lib/AccountsService"
    "/var/lib/fwupd"
  ];

  boot = {
    # Temporary RC pin until linuxPackages_latest includes Linux 7.4.
    kernelPackages = pkgs.linuxPackagesFor (
      pkgs.buildLinux {
        version = "7.4-rc1";
        modDirVersion = "7.4.0-rc1";
        src = pkgs.fetchurl {
          url = "https://github.com/torvalds/linux/archive/refs/tags/v7.4-rc1.tar.gz";
          hash = "sha256-sZ3UE/p8xAWd6NqyNDIIWOhqvcFcfE2Dnv8VsOKsOe4=";
        };
        kernelPatches = [
          pkgs.kernelPatches.bridge_stp_helper
          pkgs.kernelPatches.request_key_helper
        ];
        # Removed in 7.4; still requested by this Nixpkgs kernel configuration.
        structuredExtraConfig = {
          GOOGLE_FIRMWARE = lib.mkForce lib.kernel.unset;
          KVM_MMIO = lib.mkForce lib.kernel.unset;
        };
      }
    );
    loader = {
      efi.canTouchEfiVariables = true;
      limine = {
        enable = true;
        secureBoot.enable = true;
        resolution = lib.mkDefault "2560x1440";
        style = {
          graphicalTerminal.background = lib.mkDefault "ff000000";
          wallpapers = lib.mkOverride 900 [ ../wallpapers/limine.png ];
        };
      };
    };
  };

  system.stateVersion = "26.11";
}
