{
  imports = [
    ./hardware-configuration.nix
    ./modules/system.nix
    ./modules/filesystems.nix
    ./modules/audio.nix
    ./modules/kde-plasma.nix
    ./modules/packages.nix
    ./modules/gaming.nix
    ./modules/virtualisation
    ./modules/restic.nix
    ./modules/local-ai
  ];
}
