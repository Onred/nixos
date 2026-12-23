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
  environment.systemPackages = [ pkgs.kdePackages.plasma-vault ];
}
