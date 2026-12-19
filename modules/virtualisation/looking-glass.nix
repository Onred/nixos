{
  config,
  inputs,
  pkgs,
  username,
  ...
}:

{
  boot.kernelModules = [ "kvmfr" ];
  boot.extraModulePackages = [ config.boot.kernelPackages.kvmfr ];
  boot.extraModprobeConfig = "options kvmfr static_size_mb=128\n";
  services.udev.extraRules = ''
    SUBSYSTEM=="kvmfr", KERNEL=="kvmfr0", GROUP="kvm", MODE="0660"
  '';

  virtualisation.libvirtd.qemu.verbatimConfig = ''
    namespaces = []
    cgroup_device_acl = [
      "/dev/null", "/dev/full", "/dev/zero",
      "/dev/random", "/dev/urandom", "/dev/ptmx",
      "/dev/userfaultfd", "/dev/kvm",
      "/dev/kvmfr0"
    ]
  '';
  users.users.qemu-libvirtd.extraGroups = [ "kvm" ];
  users.users.${username}.packages = [
    (pkgs.callPackage "${inputs.looking-glass}/pkgs/by-name/lo/looking-glass-client/package.nix" { })
  ];
}
