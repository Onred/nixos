{
  config,
  pkgs,
  username,
  ...
}:

let
  lookingGlassVersion = "B7-829-cdba29f2";
  lookingGlassMemoryMB = 128;

  lookingGlassClient = pkgs.looking-glass-client.overrideAttrs (old: {
    pname = "looking-glass-client-idd";
    version = lookingGlassVersion;
    src = pkgs.fetchurl {
      name = "looking-glass-${lookingGlassVersion}.tar.gz";
      url = "https://looking-glass.io/artifact/${lookingGlassVersion}/source";
      hash = "sha256-YNcGe0+n9C1X/DG26FpIuqiGUvV9ZfpU3pjSBw/0eM4=";
    };
    patches = [ ];
    buildInputs = old.buildInputs ++ [
      pkgs.fuse3
      pkgs.usbredir
      pkgs.libunwind
      pkgs.elfutils
    ];
    postUnpack = ''
      echo ${lookingGlassVersion} > "$sourceRoot/VERSION"
      sourceRoot="$sourceRoot/client"
    '';
    # Upstream installs its desktop entry; skip the older package install hook.
    postInstall = "";
  });

in
{
  boot.kernelParams = [ "kvm.ignore_msrs=1" ];
  boot.kernelModules = [
    "kvm-amd"
    "kvmfr"
  ];
  boot.extraModulePackages = [ config.boot.kernelPackages.kvmfr ];
  boot.extraModprobeConfig = ''
    options kvmfr static_size_mb=${toString lookingGlassMemoryMB}
  '';
  services.udev.extraRules = ''
    SUBSYSTEM=="kvmfr", KERNEL=="kvmfr0", GROUP="kvm", MODE="0660"
  '';

  # VM management and access to /dev/kvmfr0.
  virtualisation.libvirtd = {
    enable = true;
    onShutdown = "shutdown";
    allowedBridges = [
      "virbr0"
      "br-vpn"
    ];
    qemu = {
      swtpm.enable = true;
      package = pkgs.qemu_kvm;
      verbatimConfig = ''
        namespaces = []
        cgroup_device_acl = [
          "/dev/null", "/dev/full", "/dev/zero",
          "/dev/random", "/dev/urandom", "/dev/ptmx",
          "/dev/userfaultfd", "/dev/kvm",
          "/dev/kvmfr0"
        ]
      '';
    };
  };

  virtualisation.spiceUSBRedirection.enable = true;
  programs.virt-manager.enable = true;

  networking = {
    networkmanager.ensureProfiles.profiles = {
      vpn-vm-bridge = {
        connection = {
          id = "vpn-vm-bridge";
          type = "bridge";
          interface-name = "br-vpn";
          autoconnect = true;
          autoconnect-ports = 1;
        };
        bridge.stp = false;
        ipv4.method = "disabled";
        ipv6.method = "disabled";
      };

      vpn-vm-vlan = {
        connection = {
          id = "vpn-vm-vlan";
          type = "vlan";
          interface-name = "enp6s0.3";
          controller = "br-vpn";
          port-type = "bridge";
          autoconnect = true;
        };
        vlan = {
          id = 3;
          parent = "enp6s0";
        };
        ipv4.method = "disabled";
        ipv6.method = "disabled";
      };
    };

    firewall.extraCommands = ''
      ip46tables -I nixos-fw 1 -i br-vpn -j nixos-fw-refuse
    '';
  };

  users.users.${username} = {
    packages = [
      pkgs.virt-viewer
      lookingGlassClient
    ];
    extraGroups = [
      "libvirtd"
      "kvm"
    ];
  };
  users.users.qemu-libvirtd.extraGroups = [ "kvm" ];

  environment.persistence."/persist".directories = [
    "/var/lib/libvirt"
    {
      directory = "/var/lib/swtpm-localca";
      mode = "0700";
    }
  ];
}
