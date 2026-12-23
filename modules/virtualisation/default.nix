{ pkgs, username, ... }:

{
  imports = [
    ./looking-glass.nix
    ./networking.nix
    ./backup.nix
  ];

  boot.kernelParams = [ "kvm.ignore_msrs=1" ];
  systemd.services.libvirtd.path = [ pkgs.libxml2.bin ];

  virtualisation.libvirtd = {
    enable = true;
    onShutdown = "shutdown";
    qemu = {
      swtpm.enable = true;
      package = pkgs.qemu_kvm;
    };
  };

  virtualisation.spiceUSBRedirection.enable = true;
  programs.virt-manager.enable = true;
  users.users.${username} = {
    packages = [ pkgs.virt-viewer ];
    extraGroups = [ "libvirtd" "kvm" ];
  };
}
