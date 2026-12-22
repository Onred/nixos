{ pkgs, username, ... }:

let
  gameShell = pkgs.replaceVarsWith {
    src = ./steam-game-shell.sh;
    isExecutable = true;
    replacements = {
      inherit (pkgs) bash gamemode coreutils power-profiles-daemon;
    };
  };
in
{
  boot.kernelModules = [ "ntsync" ];

  programs.steam = {
    enable = true;
    remotePlay.openFirewall = true;
    package = pkgs.steam.override {
      extraArgs = "-pipewire";
      extraProfile = ''
        export STEAM_GAME_LAUNCH_SHELL=${gameShell}
        export XCURSOR_PATH="${pkgs.kdePackages.breeze}/share/icons''${XCURSOR_PATH:+:$XCURSOR_PATH}"
      '';
    };
  };

  programs.gamescope.enable = true;
  programs.gamemode = {
    enable = true;
    settings.custom.end = "${gameShell} --restore-power";
  };

  users.users.${username} = {
    extraGroups = [ "gamemode" ];
    packages = with pkgs; [
      mangohud
      protonplus
    ];
  };
}
