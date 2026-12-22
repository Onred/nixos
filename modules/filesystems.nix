{ ... }:

let
  subvolume = name: {
    device = "/dev/mapper/cryptroot";
    fsType = "btrfs";
    options = [
      "subvol=${name}"
      "compress=zstd:1"
      "noatime"
    ];
  };
in
{
  boot.initrd.luks.devices.cryptroot = {
    device = "/dev/disk/by-partlabel/cryptroot";
    crypttabExtraOpts = [ "tpm2-device=auto" ];
  };

  fileSystems = {
    "/" = subvolume "root";
    "/nix" = subvolume "nix";
    "/home" = subvolume "home";
    "/swap" = subvolume "swap";

    "/boot" = {
      device = "/dev/disk/by-partlabel/ESP";
      fsType = "vfat";
      options = [ "umask=0077" ];
    };

    "/mnt/data" = {
      device = "/dev/disk/by-label/data";
      fsType = "ext4";
      options = [
        "nofail"
        "x-systemd.automount"
        "x-systemd.device-timeout=3s"
      ];
    };
  };

  zramSwap = {
    enable = true;
    memoryMax = 16 * 1024 * 1024 * 1024; # 16 GiB
  };
  swapDevices = [ { device = "/swap/swapfile"; } ];

  services.btrfs.autoScrub.enable = true;
  services.smartd.enable = true;
}
