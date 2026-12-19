{ pkgs, username, ... }:

let
  models = import ./models.nix;
  voxtype = pkgs.voxtype-onnx;

  parakeet = pkgs.linkFarm models.parakeet.directory (
    pkgs.lib.mapAttrsToList (name: sha256: {
      inherit name;
      path = pkgs.fetchurl {
        inherit sha256;
        url = "${models.parakeet.baseUrl}/${name}";
      };
    }) models.parakeet.hashes
  );

  # Nixpkgs ships the launcher but omits its QML files.
  voxtypeOsdQml = pkgs.runCommand "voxtype-osd-quickshell-qml" { } ''
    mkdir -p "$out"
    cp -r --no-preserve=mode ${voxtype.src}/quickshell/* "$out/"
  '';

  dictationConfig = (pkgs.formats.toml { }).generate "voxtype.toml" {
    engine = "parakeet";

    hotkey = {
      enabled = true;
      key = "RIGHTALT";
      mode = "push_to_talk";
    };

    audio = {
      device = "default";
      max_duration_secs = 300;
      feedback = {
        enabled = true;
        theme = "subtle";
        volume = 0.2;
      };
    };

    parakeet = {
      model = "${parakeet}";
      model_type = "tdt";
      # Streaming forces toggle activation instead of hold-to-talk.
      streaming = false;
      on_demand_loading = true;
    };

    output = {
      mode = "type";
      driver_order = [ "ydotool" "clipboard" ];
      fallback_to_clipboard = true;
    };

    text.smart_auto_submit = true;

    osd = {
      enabled = true;
      frontend = "quickshell";
    };
  };
in
{
  programs.ydotool.enable = true;

  users.users.${username} = {
    # Keyboard input for hold/release detection; virtual keyboard for typing.
    extraGroups = [
      "ydotool"
      "input"
    ];
    packages = [
      voxtype
      (pkgs.makeDesktopItem {
        name = "dictation";
        desktopName = "Dictation";
        comment = "Start or stop local voice dictation";
        exec = "${voxtype}/bin/voxtype record toggle";
        icon = "audio-input-microphone";
        categories = [
          "Utility"
          "Accessibility"
        ];
        terminal = false;
      })
    ];
  };

  systemd.user.services.voxtype = {
    description = "Local Parakeet dictation";
    wantedBy = [ "graphical-session.target" ];
    partOf = [ "graphical-session.target" ];
    after = [
      "graphical-session.target"
      "pipewire.service"
    ];
    unitConfig.ConditionUser = username;
    path = [
      pkgs.ydotool
      pkgs.wl-clipboard
      voxtype
      pkgs.quickshell
    ];
    environment = {
      YDOTOOL_SOCKET = "/run/ydotoold/socket";
      VOXTYPE_OSD_QML_PATH = "${voxtypeOsdQml}";
      # The OSD child does not receive the daemon's --config argument.
      VOXTYPE_OSD_FRONTEND = "quickshell";
    };
    serviceConfig = {
      ExecStart = "${voxtype}/bin/voxtype --config ${dictationConfig}";
      Restart = "on-failure";
      RestartSec = "3s";
    };
  };
}
