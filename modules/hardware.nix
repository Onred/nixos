{ config, pkgs, ... }:

{
  networking.networkmanager.settings.connection."ethernet.wake-on-lan" = "magic";

  services.xserver.videoDrivers = [
    "amdgpu"
    "nvidia"
  ];

  hardware.nvidia = {
    open = true;
    nvidiaSettings = false;
    branch = "latest";
    # Temporary compatibility for NVIDIA 615.78.08 on Linux 7.4.
    package =
      let
        driver = config.boot.kernelPackages.nvidiaPackages.latest;
      in
      driver
      // {
        open = driver.open.overrideAttrs (old: {
          patches = (old.patches or [ ]) ++ [
            (pkgs.writeText "nvidia-linux-7.4.patch" ''
              --- a/kernel-open/nvidia-uvm/uvm_hmm.c
              +++ b/kernel-open/nvidia-uvm/uvm_hmm.c
              @@ -4040 +4040 @@
              -           (vma->vm_flags & VM_SPECIAL) ||
              +           (vma->vm_flags & (VM_IO | VM_DONTEXPAND | VM_PFNMAP | VM_MIXEDMAP)) ||
              @@ -4042 +4042 @@
              -           is_vm_hugetlb_page(vma);
              +           vma_is_hugetlb(vma);
              --- a/kernel-open/nvidia-drm/nvidia-drm-drv.c
              +++ b/kernel-open/nvidia-drm/nvidia-drm-drv.c
              @@ -67 +67 @@
              -#include <drm/drm_fb_helper.h>
              +#include <drm/clients/drm_fbdev_helper.h>
            '')
          ];
        });
      };
    modesetting.enable = true;
    moduleParams.nvidia.NVreg_TemporaryFilePath = "/var/tmp";
  };

  # Plasma Wayland discovers GPUs at runtime; avoid Xorg's fixed PRIME bus IDs.
  services.switcherooControl.enable = true;

  fileSystems."/mnt/data" = {
    device = "/dev/disk/by-label/data";
    fsType = "ext4";
    options = [
      "nofail"
      "x-systemd.automount"
      "x-systemd.device-timeout=3s"
    ];
  };

  services.btrfs.autoScrub.enable = true;
  services.smartd.enable = true;

  services.pipewire.extraConfig.pipewire."50-evo4-stereo-sink" = {
    "context.modules" = [
      {
        # Remap one stereo pair; no multi-device combine scheduling is needed.
        name = "libpipewire-module-loopback";
        args = {
          "node.description" = "Audient EVO 4";
          "capture.props" = {
            "node.name" = "evo4_stereo";
            "media.class" = "Audio/Sink";
            "audio.position" = [
              "FL"
              "FR"
            ];
            "priority.session" = 2000;
          };
          "playback.props" = {
            "node.name" = "output.evo4_stereo";
            "target.object" = "alsa_output.usb-Audient_EVO4-00.pro-output-0";
            "audio.position" = [
              "AUX0"
              "AUX1"
            ];
            "stream.dont-remix" = true;
            "node.passive" = true;
          };
        };
      }
    ];
  };

  services.pipewire.wireplumber.extraConfig."50-evo4-pro-audio" = {
    "monitor.alsa.rules" = [
      {
        matches = [
          { "node.name" = "~alsa_output.usb-Audient_EVO4.*"; }
          { "node.name" = "~alsa_input.usb-Audient_EVO4.*"; }
        ];
        actions.update-props = {
          # IRQ scheduling resyncs when EVO4 capture/playback reopen with different periods.
          "api.alsa.disable-tsched" = false;
          # Keep the EVO4 open: playback restarts otherwise cause prolonged popping.
          "session.suspend-timeout-seconds" = 0;
          "node.pause-on-idle" = false;
        };
      }
      {
        matches = [
          {
            "device.name" = "~alsa_card.usb-Audient_EVO4.*";
          }
        ];
        actions.update-props = {
          "device.profile" = "pro-audio";
          "device.nick" = "Audient EVO 4";
        };
      }
    ];
  };
}
