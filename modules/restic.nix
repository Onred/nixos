{ username, ... }:

{
  services.restic.backups.desktop = {
    repository = "/mnt/data/backups/restic";
    passwordFile = "/var/lib/restic/password";
    initialize = true;
    inhibitsSleep = true;

    paths = [
      "/home/${username}"
      "/etc/machine-id"
      "/etc/NetworkManager/system-connections"
      "/var/lib"
      "/var/log"
    ];

    exclude = [
      "/home/${username}/.cache"
      "/home/${username}/.local/share/Trash"
      "/var/lib/restic/password"
    ];

    pruneOpts = [
      "--keep-daily 7"
      "--keep-weekly 5"
      "--keep-monthly 12"
      "--keep-yearly 3"
    ];

    timerConfig = {
      OnCalendar = "daily";
      Persistent = true;
      RandomizedDelaySec = "1h";
    };
  };

  systemd.services.restic-backups-desktop.unitConfig = {
    ConditionPathExists = "/var/lib/restic/password";
    RequiresMountsFor = "/mnt/data";
  };
}
