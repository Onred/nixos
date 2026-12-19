{ config, pkgs, ... }:

let
  desktop = config.services.restic.backups.desktop;
  copy = "/var/lib/work-backup.%i";
in
{
  virtualisation.libvirtd.hooks.qemu.work-backup =
    pkgs.writeShellScript "work-backup" (builtins.readFile ./backup.sh);

  # Each job sees its own copy at the same path for Restic retention.
  systemd.services."work-backup@" = {
    unitConfig.RequiresMountsFor = "/mnt/data";
    environment = {
      RESTIC_REPOSITORY = desktop.repository;
      RESTIC_PASSWORD_FILE = desktop.passwordFile;
    };
    serviceConfig = {
      Type = "oneshot";
      BindReadOnlyPaths = "${copy}:/run/work-backup";
      ExecStart = "${desktop.package}/bin/restic backup --tag work --retry-lock 10m /run/work-backup";
      ExecStartPost = "${pkgs.coreutils}/bin/rm -rf -- ${copy}";
    };
  };
}
