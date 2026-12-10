{ pkgs, lib }:
let
  release = "7.3.5-2";
  version = lib.head (lib.splitString "-" release);
  nvidiaVersion = "620.73.04";
  nvidiaUserspace = pkgs.linuxPackages_latest.nvidiaPackages.mkDriver {
    version = nvidiaVersion;
    sha256_64bit = "sha256-tfLi1dqENbMlOTBAFbib9+si/grsjNaQW3puip+bjxs=";
    sha256_aarch64 = "sha256-45QZFS3Hs9hN4tKRrfmripADVpZQqksB7pAEZaS+XkA=";
    openSha256 = "sha256-+GPU2bXC/QWZTt0eH3dTvI0bMAta1GCdU2WFI4E4LWE=";
    settingsSha256 = "sha256-Wrv0F7Eo9X/0Xv5DclI9aIe3FcRtbu9okQJuWBjL8es=";
    persistencedSha256 = "sha256-QOndl1q7veD5aB6AfEe0/K2QHR8+ftLsei/aQrUCN3Q=";
  };
  modDirVersion = "${release}-cachyos-eac";

  fetch = file: hash: pkgs.fetchurl {
    urls = [
      "https://archive.cachyos.org/archive/cachyos/${file}"
      "https://cdn77.cachyos.org/repo/x86_64/cachyos/${file}"
      "https://us.cachyos.org/repo/x86_64/cachyos/${file}"
    ];
    inherit hash;
  };
  unpack = name: src: pkgs.runCommand name { nativeBuildInputs = [ pkgs.zstd ]; } ''
    mkdir -p "$out"
    tar -xf ${src} -C "$out"
  '';

  kernelArchive = unpack "cachyos-eac-kernel-archive-${release}" (fetch
    "linux-cachyos-eac-${release}-x86_64.pkg.tar.zst"
    "sha256-i5PoJSXsbmdX1rHY+yLGG0cJ+7YjmuqZEX6d+ZIHi/k=");
  nvidiaArchive = unpack "cachyos-eac-nvidia-archive-${release}" (fetch
    "linux-cachyos-eac-nvidia-open-${release}-x86_64.pkg.tar.zst"
    "sha256-HiU8372EjQTFLmm78gefNkCI6oF5v3FtxU/+POnTZb4=");
  bootArchive = unpack "cachyos-eac-systemd-boot-archive" (fetch
    "systemd-boot-cachyos-signed-262.2_1-1-x86_64.pkg.tar.zst"
    "sha256-VVOov5qZydkkFEFOmRT7A1YIrr8AnDea8NNnJXqt/KY=");
  keyArchive = unpack "cachyos-eac-key-archive" (fetch
    "cachyos-eac-signing-key-1-2-any.pkg.tar.zst"
    "sha256-qnr47+0KwggYoPxCMiFQckI3arqzJJusQVJN3ztLxI0=");

  certificate = "${keyArchive}/usr/share/cachyos-eac/cachyos-eac-ca.crt";
  certificateDER = "${keyArchive}/usr/share/cachyos-eac/cachyos-eac-ca.der";

  bootloader = pkgs.runCommand "cachyos-eac-systemd-boot-verified" {
    nativeBuildInputs = [ pkgs.sbsigntool pkgs.openssl ];
  } ''
    test "$(sha256sum ${certificateDER} | cut -d' ' -f1)" = 2decb6430e3ad1221a4e6fd32000297f13be51dc76ab76f41f26fe44c5e836ad
    mkdir -p "$out"
    cp ${bootArchive}/usr/lib/systemd/boot/efi/systemd-bootx64.efi.signed "$out/systemd-bootx64.efi"
    sbverify --cert ${certificate} "$out/systemd-bootx64.efi"
  '';
  # NixOS calls kernel.override even for a prebuilt kernel. Accept its normal
  # arguments, but reject requests that would require changing the signed image.
  kernel = lib.makeOverridable (
    {
      kernelPatches ? [ ],
      randstructSeed ? "",
      ...
    }:
    assert lib.assertMsg (kernelPatches == [ ] && randstructSeed == "")
      "The signed EAC kernel cannot be patched or rebuilt.";
    pkgs.runCommand "linux-cachyos-eac-${release}" {
      nativeBuildInputs = [ pkgs.sbsigntool pkgs.linux-scripts ];
      passthru = {
        inherit version;
        buildDTBs = false;
        target = "bzImage";
        inherit modDirVersion;
        configfile = "${kernel}/config";
        # The systemd initrd needs to know that this prebuilt kernel loads modules.
        config.isSet = name: name == "MODULES";
        config.isYes = name: name == "MODULES";
        features = {
          efiBootStub = true;
          ia32Emulation = true;
          netfilterRPFilter = true;
        };
        kernelAtLeast = otherVersion: lib.versionAtLeast version otherVersion;
        kernelOlder = otherVersion: lib.versionOlder version otherVersion;
      };
    } ''
      mkdir -p "$out/lib"
      cp -a ${kernelArchive}/usr/lib/modules "$out/lib/"
      cp "$out/lib/modules/${modDirVersion}/vmlinuz" "$out/bzImage"
      sbverify --cert ${certificate} "$out/bzImage"
      extract-ikconfig "$out/bzImage" > "$out/config"
    ''
  ) { };

  nvidia = pkgs.runCommand "cachyos-eac-nvidia-open-${nvidiaVersion}" {
    nativeBuildInputs = [ pkgs.kmod pkgs.zstd ];
    passthru = { version = nvidiaVersion; };
  } ''
    mkdir -p "$out/lib"
    cp -a ${nvidiaArchive}/usr/lib/modules "$out/lib/"
    for module in "$out"/lib/modules/${modDirVersion}/extramodules/*.ko.zst; do
      if [ "$(modinfo -F version "$module")" != ${lib.escapeShellArg nvidiaVersion} ]; then
        echo "Signed NVIDIA module does not match Nixpkgs userspace ${nvidiaVersion}" >&2
        exit 1
      fi
      case "$(modinfo -F vermagic "$module")" in
        '${modDirVersion} '*) ;;
        *)
          echo "Signed NVIDIA module was built for a different kernel" >&2
          exit 1
          ;;
      esac
    done
  '';

  # NixOS's multi-package aggregator expects per-module .cer sidecars used
  # by Nix-built kernels. CachyOS embeds its trust key in the signed image.
  # Merge these two immutable trees without its certificate-injection path.
  modules = pkgs.runCommand "cachyos-eac-signed-modules-${release}" {
    nativeBuildInputs = [ pkgs.kmod ];
  } ''
    mkdir -p "$out/lib"
    cp -a ${kernel}/lib/modules "$out/lib/"
    chmod -R u+w "$out"
    cp -a ${nvidia}/lib/modules/${modDirVersion}/extramodules "$out/lib/modules/${modDirVersion}/"
    depmod -b "$out" -a ${modDirVersion}
  '';
in {
  driver = nvidiaUserspace // { open = nvidia; };
  inherit kernel nvidia modules bootloader certificate certificateDER modDirVersion nvidiaVersion;
}
