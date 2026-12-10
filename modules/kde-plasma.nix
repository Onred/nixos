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

  systemd.user.services.plasma-login-powerdevil = {
    description = "PowerDevil for the login screen";
    wantedBy = [ "plasma-login-wayland.target" ];
    partOf = [ "plasma-login-wayland.target" ];
    after = [ "plasma-login-kwin_wayland.service" ];
    unitConfig.ConditionUser = "plasmalogin";
    serviceConfig = {
      ExecStart = "${pkgs.kdePackages.powerdevil}/libexec/org_kde_powerdevil";
      Type = "dbus";
      BusName = "org.kde.Solid.PowerManagement";
      TimeoutStopSec = "5s";
      Restart = "on-failure";
    };
  };

  systemd.user.paths.plasma-refresh-application-menu = {
    wantedBy = [ "graphical-session.target" ];
    partOf = [ "graphical-session.target" ];
    unitConfig.ConditionUser = username;
    pathConfig.PathChanged = "%h/.local/share/applications";
  };
  systemd.user.services.plasma-refresh-application-menu = {
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${pkgs.kdePackages.kservice}/bin/kbuildsycoca6 --noincremental";
    };
  };

  programs.kdeconnect.enable = true;
  environment.systemPackages = [ pkgs.kdePackages.plasma-vault ];

  environment.persistence."/persist".directories = [
    {
      directory = "/var/lib/plasmalogin";
      user = "plasmalogin";
      group = "plasmalogin";
      mode = "0750";
    }
  ];
}
