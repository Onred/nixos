{ config, username, ... }:

let
  home = config.users.users.${username}.home;
  desktop = config.services.restic.backups.desktop;
in
{
  services.restic.backups.desktop = {
    repository = "/mnt/data/backups/restic";
    passwordFile = "/var/lib/restic/password";
    initialize = true;
    inhibitsSleep = true;

    paths = [ home ];
    exclude = map (path: "${home}/${path}") [
      ".cache"
      ".local/share/Trash"
      ".codex/packages"
      ".codex/.tmp"
      ".codex/cache"
      ".npm/_cacache"
      ".npm/_npx"
      ".config/CurseForge/Cache"
      ".config/CurseForge/Code Cache"
      ".config/CurseForge/agent/FileCache"
      # Keep Steam userdata and Proton prefixes, which can contain saves.
      ".local/share/Steam/steamapps/common"
      ".local/share/Steam/steamapps/downloading"
      ".local/share/Steam/steamapps/shadercache"
      ".local/share/Steam/steamapps/temp"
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
    ConditionPathExists = desktop.passwordFile;
    RequiresMountsFor = "/mnt/data";
  };
}
