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
  boot.initrd.luks.devices.cryptroot.device = "/dev/disk/by-partlabel/cryptroot";

  fileSystems = {
    "/" = subvolume "root";
    "/nix" = subvolume "nix";
    "/persist" = subvolume "persist";
    "/home" = subvolume "home";
    "/swap" = subvolume "swap";

    "/boot" = {
      device = "/dev/disk/by-partlabel/ESP";
      fsType = "vfat";
      options = [ "umask=0077" ];
    };
  };

  swapDevices = [ { device = "/swap/swapfile"; } ];
}
