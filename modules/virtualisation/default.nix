{ pkgs, username, ... }:

{
  imports = [
    ./looking-glass.nix
    ./backup.nix
  ];

  boot.kernelParams = [ "kvm.ignore_msrs=1" ];
  systemd.services.libvirtd.path = [ pkgs.libxml2.bin ];

  # Block suspend for the lifetime of QEMU while allowing the display to sleep.
  systemd.services.work-awake.serviceConfig.ExecStart = ''
    ${pkgs.systemd}/bin/systemd-inhibit --what=sleep --who="Work VM" --why="Windows is running" \
      ${pkgs.procps}/bin/pidwait -F /run/libvirt/qemu/work.pid
  '';

  virtualisation.libvirtd = {
    enable = true;
    allowedBridges = [ "virbr0" "br-vpn" ];
    hooks.qemu.work-network =
      pkgs.writeShellScript "work-network" (builtins.readFile ./check-network.sh);
    hooks.qemu.work-awake =
      pkgs.writeShellScript "work-awake" (builtins.readFile ./work-awake.sh);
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
