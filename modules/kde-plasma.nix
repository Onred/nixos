{ pkgs, username, ... }:

{
  services.desktopManager.plasma6.enable = true;
  services.displayManager = {
    plasma-login-manager.enable = true;
    autoLogin = {
      enable = true;
      user = username;
    };
  };

  programs.kdeconnect.enable = true;

  # Restart Plasma's idle timers even when Wake-on-LAN wakes the PC without input.
  powerManagement.resumeCommands = ''
    busctl --user --machine=${username}@.host --auto-start=no call \
      org.kde.Solid.PowerManagement /org/kde/Solid/PowerManagement \
      org.kde.Solid.PowerManagement loadProfile b true
  '';

  environment.systemPackages = [ pkgs.kdePackages.plasma-vault ];
}
