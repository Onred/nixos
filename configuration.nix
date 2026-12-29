{
  imports = [
    ./hardware-configuration.nix
    ./modules/system.nix
    ./modules/networking.nix
    ./modules/filesystems.nix
    ./modules/audio.nix
    ./modules/kde-plasma.nix
    ./modules/packages.nix
    ./modules/gaming
    ./modules/virtualisation
    ./modules/restic.nix
    ./modules/local-ai
  ];
}
