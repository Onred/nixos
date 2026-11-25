{ pkgs, lib, ... }:
{
  boot.loader = {
    systemd-boot = {
      enable = true;
      configurationLimit = 6;
      editor = false;
      # Sign normal kernels and systemd-boot with this machine's enrolled key.
      extraInstallCommands = lib.mkDefault ''
        for entry in /boot/loader/entries/*.conf; do
          while read -r key path rest; do
            if [ "$key" = linux ]; then
              ${pkgs.sbctl}/bin/sbctl sign "/boot$path"
            fi
          done < "$entry"
        done
        ${pkgs.sbctl}/bin/sbctl sign /boot/EFI/systemd/systemd-bootx64.efi
        ${pkgs.sbctl}/bin/sbctl sign /boot/EFI/BOOT/BOOTX64.EFI
      '';
    };
    timeout = 8;
    efi.canTouchEfiVariables = true;
  };
}
