{
  fullName,
  hostName,
  lib,
  pkgs,
  username,
  ...
}:

{
  boot.kernelPackages = pkgs.linuxPackages_latest;
  boot.loader = {
    systemd-boot.enable = lib.mkForce false;
    timeout = 8;
    efi.canTouchEfiVariables = true;
  };

  boot.lanzaboote = {
    enable = true;
    pkiBundle = "/var/lib/sbctl";
    configurationLimit = 4; # Maximum supported by Lanzaboote with measured boot.
    measuredBoot = {
      enable = true;
      pcrs = [ 0 4 7 ];
    };
  };

  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];
  nixpkgs.config.allowUnfree = true;

  networking = {
    hostName = hostName;
    networkmanager = {
      enable = true;
      # NetworkManager reads the global default as a bitmask. 64 enables magic packets.
      settings.connection."ethernet.wake-on-lan" = 64;
      # Supports the imperatively imported OpenVPN connection; no declarative VPN config here.
      plugins = [ pkgs.networkmanager-openvpn ];
    };
  };

  hardware.bluetooth.enable = true;
  hardware.graphics.enable = true;
  services.xserver.videoDrivers = [ "nvidia" ];
  hardware.nvidia = {
    open = true;
    nvidiaSettings = false;
    branch = "latest";
    moduleParams.nvidia.NVreg_TemporaryFilePath = "/var/tmp";
  };

  time.timeZone = "Asia/Tokyo";
  i18n.defaultLocale = "en_US.UTF-8";

  users = {
    mutableUsers = true;
    users.${username} = {
      isNormalUser = true;
      description = fullName;
      extraGroups = [
        "networkmanager"
        "wheel"
      ];
    };
  };

  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 30d";
  };

  services.journald.settings.Journal = {
    SystemMaxUse = "4G";
    MaxRetentionSec = "30day";
  };

  systemd.coredump.settings.Coredump = {
    MaxUse = "4G";
    KeepFree = "1G";
  };

  system.stateVersion = "26.11";
}
