{ pkgs, lib, username, ... }:

let
  models = import ./models.nix;

  # The ONNX build of voxtype: same daemon, same hotkey/output behaviour, but
  # it carries the Parakeet (FastConformer TDT) engine on top of whisper.cpp.
  voxtype = pkgs.voxtype-onnx;

  # voxtype accepts an absolute model directory, so the model lives in the Nix
  # store instead of ~/.local/share (which this machine wipes on reboot).
  #
  # The fetched files are copied into one directory under the exact names
  # ParakeetUnified looks for, rather than symlinked in: the encoder keeps its
  # weights in the sibling `encoder.int8.onnx.data` file, and ONNX Runtime
  # resolves that name next to the model file it opened, so a path that gets
  # canonicalised out of this directory loses the weights.
  parakeetFetch = f: pkgs.fetchurl {
    url = "${models.parakeet.baseUrl}/${f.name}";
    sha256 = f.sha256;
  };

  parakeetModel = pkgs.runCommand "parakeet-unified-en-0.6b-int8" { } (
    ''
      mkdir -p "$out"
    ''
    + lib.concatMapStringsSep
      "\n"
      (f: ''cp --no-preserve=mode "${parakeetFetch f}" "$out/${f.name}"'')
      models.parakeet.files
  );

  dictationConfig = (pkgs.formats.toml { }).generate "voxtype.toml" {
    engine = "parakeet";
    hotkey.enabled = false;
    audio.device = "default";
    parakeet = {
      model = "${parakeetModel}";

      # The unified export is the cache-aware streaming variant: the batch TDT
      # loader in parakeet-rs looks for `decoder_joint-model.onnx` and will not
      # accept these files, so streaming is mandatory for this model, not just
      # a nicety. Voxtype promotes push-to-talk to toggle activation on its own
      # when streaming is on.
      streaming = true;

      # Chunk sizes have to land on a FastConformer block boundary: 8 mel
      # frames, and there are 100 mel frames per second, so every value must be
      # a multiple of 0.08 s. Voxtype 1.1.1's own defaults (0.5 / 1.5 / 0.5)
      # violate that and the engine refuses to load, hence spelling them out.
      streaming_chunk_secs = 0.56;
      streaming_left_context_secs = 5.6;
      streaming_right_context_secs = 0.56;

      # Keep ~1.3 GB of weights resident instead of re-reading 633 MB per
      # dictation (a cold load costs 0.8 s).
      on_demand_loading = false;
    };
    output = {
      mode = "type";
      driver_order = [ "ydotool" "clipboard" ];
      fallback_to_clipboard = true;
    };
  };
in
{
  programs.ydotool.enable = true;
  users.users.${username} = {
    extraGroups = [ "ydotool" ];
    packages = [
      voxtype
      (pkgs.makeDesktopItem {
        name = "dictation";
        desktopName = "Dictation";
        comment = "Start or stop local voice dictation";
        exec = "${voxtype}/bin/voxtype record toggle";
        icon = "audio-input-microphone";
        categories = [ "Utility" "Accessibility" ];
        terminal = false;
      })
    ];
  };

  systemd.user.services.voxtype = {
    description = "Local Parakeet dictation";
    wantedBy = [ "graphical-session.target" ];
    partOf = [ "graphical-session.target" ];
    after = [ "graphical-session.target" "pipewire.service" ];
    unitConfig.ConditionUser = username;
    path = [ pkgs.ydotool pkgs.wl-clipboard ];
    environment.YDOTOOL_SOCKET = "/run/ydotoold/socket";
    serviceConfig = {
      ExecStart = "${voxtype}/bin/voxtype --config ${dictationConfig}";
      Restart = "on-failure";
      RestartSec = "3s";
    };
  };
}
