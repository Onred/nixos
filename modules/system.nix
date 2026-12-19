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
    users.root.hashedPasswordFile = "/persist/secrets/root-password-hash";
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

  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 30d";
  };

  environment.persistence."/persist".directories = [
    "/var/lib/AccountsService"
    "/var/lib/fwupd"
  ];

  system.stateVersion = "26.11";
}
