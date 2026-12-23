{ pkgs, username, ... }:

let
  gameShell = pkgs.writeShellScript "steam-game-shell" ''
    # Steam cannot use the privileged gamemoded wrapper.
    gamemoded=${pkgs.gamemode}/bin/gamemoded
    ${builtins.readFile ./gamemode.sh}
  '';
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
    # Release a brief profile hold to restore Plasma's AMD P-State preference.
    settings.custom.end = "${pkgs.power-profiles-daemon}/bin/powerprofilesctl launch -- ${pkgs.coreutils}/bin/true";
  };

  users.users.${username} = {
    extraGroups = [ "gamemode" ];
    packages = with pkgs; [
      mangohud
      protonplus
    ];
  };
}
