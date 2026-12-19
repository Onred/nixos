{
  config,
  inputs,
  pkgs,
  username,
  ...
}:

let
  client = pkgs.callPackage "${inputs.looking-glass}/pkgs/by-name/lo/looking-glass-client/package.nix" { };
in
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

  # The work VM exposes its SPICE fallback on localhost:5901.
  environment.etc."looking-glass-client.ini".text = ''
    [spice]
    port=5901
  '';

  users.users.${username}.packages = [
    (client.overrideAttrs (old: {
      # The package builds in client/, but the input fix also touches repos/LGMP.
      postPatch = (old.postPatch or "") + ''
        patch -d .. -p1 < ${./looking-glass-input.patch}
      '';
    }))
  ];
}
