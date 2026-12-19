{ pkgs, lib }:
let
  # Bazzite 45.20261207, Fedora 45 OGC x86_64. Update these together.
  release = "7.3.6-ogc4.1.fc45.x86_64";
  version = lib.head (lib.splitString "-" release);
  nvidiaVersion = "620.85.02";

  layer =
    repo: digest:
    pkgs.fetchurl {
      url = "https://ghcr.io/v2/ublue-os/${repo}/blobs/sha256:${digest}";
      sha256 = digest;
      curlOptsList = [
        "-H"
        "Authorization: Bearer QQ=="
      ];
    };
  extra = layer "akmods-extra" "0a2b3c80bfb0fa4bc8efc7eb0cec6f94652ca11fc0e4b8577bfc4545f8086d41";
  graphics = layer "akmods-nvidia-open" "ca293327ea34949167af80371d68bf6d248842ea6e231971fdf59458cd36d649";

  certificate = pkgs.fetchurl {
    url = "https://raw.githubusercontent.com/ublue-os/akmods/main/certs/public_key.der";
    hash = "sha256-TlxoR0yxM/2JhNlZl2LOzpEAw+bNipcJrqq9hd2ecNE=";
  };
  certificatePEM =
    pkgs.runCommand "universal-blue-kernel.pem" { nativeBuildInputs = [ pkgs.openssl ]; }
      ''
        openssl x509 -inform DER -in ${certificate} -out "$out"
      '';

  shim = pkgs.fetchurl {
    url = "https://kojipkgs.fedoraproject.org/packages/shim/16.1/7/x86_64/shim-x64-16.1-7.x86_64.rpm";
    hash = "sha256-ChGfNIjl2ifKVcGGTujhMa+l7PJ2iThboJuAXrAN1gg=";
  };
  grub = pkgs.fetchurl {
    url = "https://kojipkgs.fedoraproject.org/packages/grub2/2.12/83.fc45/x86_64/grub2-efi-x64-2.12-83.fc45.x86_64.rpm";
    hash = "sha256-wglogYbUAyN/R5tmaTH4d4z7OwcAqzDdmb9H85YbWuw=";
  };
  bootloader =
    pkgs.runCommand "ogc-eac-fedora-bootloader"
      {
        nativeBuildInputs = [
          pkgs.rpm
          pkgs.cpio
        ];
      }
      ''
        rpm2cpio ${shim} | cpio -idm --quiet
        rpm2cpio ${grub} | cpio -idm --quiet
        mkdir -p "$out"
        cp usr/lib/efi/shim/*/EFI/fedora/{shimx64,mmx64}.efi "$out/"
        cp usr/lib/efi/grub2/*/EFI/fedora/grubx64.efi "$out/"
      '';

  kernel = lib.makeOverridable (
    {
      kernelPatches ? [ ],
      randstructSeed ? "",
      ...
    }:
    assert lib.assertMsg (
      kernelPatches == [ ] && randstructSeed == ""
    ) "The signed OGC kernel cannot be patched or rebuilt.";
    pkgs.runCommand "linux-ogc-${release}"
      {
        nativeBuildInputs = [
          pkgs.rpm
          pkgs.cpio
          pkgs.kmod
          pkgs.sbsigntool
        ];
        passthru = {
          inherit version;
          modDirVersion = release;
          configfile = "${kernel}/config";
          config.isSet = name: name == "MODULES";
          config.isYes = name: name == "MODULES";
          target = "bzImage";
          buildDTBs = false;
          features = {
            ia32Emulation = true;
            netfilterRPFilter = true;
          };
          kernelAtLeast = lib.versionAtLeast version;
          kernelOlder = lib.versionOlder version;
        };
      }
      ''
        tar -xf ${extra} --wildcards \
          'kernel-rpms/kernel-core-${release}.rpm' \
          'kernel-rpms/kernel-modules-${release}.rpm' \
          'rpms/kmods/kmod-kvmfr-${release}-*.rpm'
        tar -xf ${graphics} --wildcards 'rpms/kmods/kmod-nvidia-${release}-*.rpm'

        unpack_rpm() {
          if [ "$#" -ne 1 ]; then
            echo "Expected one matching RPM, found: $*" >&2
            exit 1
          fi
          rpm2cpio "$1" | cpio -idm --quiet
        }
        unpack_rpm kernel-rpms/kernel-core-${release}.rpm
        unpack_rpm kernel-rpms/kernel-modules-${release}.rpm
        unpack_rpm rpms/kmods/kmod-kvmfr-${release}-*.rpm
        unpack_rpm rpms/kmods/kmod-nvidia-${release}-*.rpm

        modroot=lib/modules/${release}
        mkdir -p "$out/lib/modules"
        cp "$modroot/vmlinuz" "$out/bzImage"
        cp "$modroot/config" "$out/config"
        sbverify --cert ${certificatePEM} "$out/bzImage"
        grep -Fx 'CONFIG_KVM_AMD=m' "$out/config"
        grep -Fx 'CONFIG_VFIO_PCI=m' "$out/config"
        grep -Fx 'CONFIG_BPF_LSM=y' "$out/config"
        rm -f "$modroot"/{vmlinuz,config,build,source}

        test -f "$modroot/extra/kvmfr/kvmfr.ko.xz"
        for name in nvidia nvidia-drm nvidia-modeset nvidia-uvm nvidia-peermem; do
          module="$modroot/extra/nvidia/$name.ko.xz"
          test "$(modinfo -F version "$module")" = ${nvidiaVersion}
        done
        for module in "$modroot"/extra/{kvmfr,nvidia}/*.ko.xz; do
          case "$(modinfo -F vermagic "$module")" in
            '${release} '*) ;;
            *) echo "$module was built for a different kernel" >&2; exit 1 ;;
          esac
        done
        mv "$modroot" "$out/lib/modules/"
        depmod -b "$out" ${release}
        for module in nvme xhci_pci ahci usb_storage usbhid sd_mod dm_crypt btrfs vfat; do
          modprobe --show-depends --dirname "$out" --set-version ${release} "$module" >/dev/null
        done
      ''
  ) { };

  inherit (pkgs.linuxPackages_latest) nvidiaPackages;
  userspace = lib.findFirst (driver: driver.version == nvidiaVersion) fallback (with nvidiaPackages; [
    latest
    production
    new_feature
    beta
    vulkan_beta
  ]);

  fallback =
    assert lib.assertMsg (nvidiaVersion == "620.85.02")
      "No matching packaged OGC NVIDIA driver. Update the fallback version and hashes.";
    nvidiaPackages.mkDriver {
      version = nvidiaVersion;
      sha256_64bit = "sha256-fk2KHmkMo9S5vVZQ0ZRQuGTvlw600Kizp038uEOV5TQ=";
      openSha256 = "sha256-pMAfJikevW482raBJdRBfqMwP9tJemA2znTVJRumPCo=";
      useSettings = false;
      usePersistenced = false;
    };
in
{
  inherit
    bootloader
    certificate
    certificatePEM
    kernel
    ;
  driver = userspace // {
    open = kernel;
  };
}
