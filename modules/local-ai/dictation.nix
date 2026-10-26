{ pkgs, lib, username, ... }:

let
  models = import ./models.nix;

  # The ONNX build of voxtype: same daemon, same hotkey/output behaviour, but
  # it carries the Parakeet (FastConformer TDT) engine on top of whisper.cpp.
  voxtype = pkgs.voxtype-onnx;

  # voxtype accepts an absolute model directory, so the model lives in the Nix
  # store instead of ~/.local/share (which this machine wipes on reboot).
  #
  # The fetched files are copied into one directory under the names the batch TDT
  # loader asks for (`encoder-model.int8.onnx`, `decoder_joint-model.int8.onnx`,
  # `vocab.txt`, `config.json`) rather than symlinked in, so the directory stays
  # self-contained whichever path the engine opens.
  parakeetFetch = f: pkgs.fetchurl {
    url = "${models.parakeet.baseUrl}/${f.name}";
    sha256 = f.sha256;
  };

  parakeetModel = pkgs.runCommand "parakeet-ultra-int8" { } (
    ''
      mkdir -p "$out"
    ''
    + lib.concatMapStringsSep
      "\n"
      (f: ''cp --no-preserve=mode "${parakeetFetch f}" "$out/${f.name}"'')
      models.parakeet.files
  );

  # voxtype's own on-screen dictation panel: a 400x48 waveform bar, anchored
  # bottom-centre of the focused output, that the daemon raises while it is
  # recording and hides again when the state file goes back to `idle`. The
  # frontend is Quickshell (KWin speaks wlr-layer-shell), which needs a QML tree
  # that nixpkgs does not install: the package ships the `voxtype-osd` dispatcher
  # and `voxtype-osd-quickshell` launcher, but no `shell.qml`, so the daemon
  # spawns the child, it fails three times, and the supervisor gives up.
  #
  # The tree is pinned to the same release as the package and handed to the
  # launcher through VOXTYPE_OSD_QML_PATH. The upstream alternative, `voxtype
  # setup quickshell`, copies it into ~/.local/share, which this machine wipes.
  # fetchzip hashes the unpacked tree here, not the tarball it downloads.
  voxtypeOsdSource = pkgs.fetchzip {
    url = "https://github.com/peteonrails/voxtype/archive/refs/tags/v1.1.1.tar.gz";
    sha256 = "sha256-7Djbq7nUIqL3afCEYKnPWtRnx4jXBvhY4iA1m/4w8Ak=";
  };

  voxtypeOsdQml = pkgs.runCommand "voxtype-osd-quickshell-qml" { } ''
    mkdir -p "$out"
    cp -r --no-preserve=mode ${voxtypeOsdSource}/quickshell/* "$out/"
  '';

  dictationConfig = (pkgs.formats.toml { }).generate "voxtype.toml" {
    engine = "parakeet";

    # Push to talk: hold Right Alt, talk, let go and the recording ends. This is
    # voxtype's own key listener reading /dev/input (hence the `input` group on
    # the user below), because a desktop shortcut cannot react to a key *release*
    # and Plasma custom shortcuts have no press/release pair.
    hotkey = {
      enabled = true;
      key = "RIGHTALT";
      mode = "push_to_talk";
    };

    audio = {
      device = "default";

      # Safety cap on a held recording: 5 minutes, well past any dictation, so a
      # key forgotten in the held position cannot fill the microphone buffer
      # forever. voxtype transcribes what it has when the cap fires.
      max_duration_secs = 300;

      # The cues stay on but sit just under audible. Nothing is typed while the key
      # is held and the panel is not always in view, so the start/stop clicks and
      # the error tone are the only sign a session is live or failed; `subtle` is
      # already a pair of 50 ms clicks and `volume` turns them down without losing
      # the error cue, which `enabled = false` would mute along with everything
      # else. Range is 0.0 (silent) to 1.0.
      feedback = {
        enabled = true;
        theme = "subtle";
        volume = 0.2;
      };
    };

    parakeet = {
      model = "${parakeetModel}";
      model_type = "tdt";

      # Batch rather than streaming is what makes push-to-talk possible: voxtype
      # force-promotes `push_to_talk` to `toggle` whenever the cache-aware
      # streaming pipeline is on, because partials typed at the cursor clobber the
      # held-key state on libinput-backed compositors and the release never fires.
      # Batch is also the faster path per word: 0.14 s of inference for 7.4 s of
      # speech, 0.54 s for 31 s, 1.36 s for 62 s, 3.9 s for 125 s, 6.7 s for 188 s,
      # against 45 s for the whisper stack this replaced. Nothing is chunked or trimmed
      # on this path: the whole recording goes into one transcribe call.
      streaming = false;

      # Load the model per dictation instead of keeping ~1.2 GB of weights resident
      # for the whole session. The daemon starts the load in the background when the
      # recording starts and only waits for it when the key is released, so the
      # ~0.7 s cold load is hidden by any recording longer than a second; only
      # sub-second dictations notice. Freeing the model is worth more here than the
      # latency, because Strata holds 40 GiB of the 60 GiB installed and the ONNX
      # session peaks near 1.2 GiB on top of that.
      #
      # There is no "stay warm for two idle minutes" option: voxtype's
      # `cold_model_timeout_secs` evicts idle *secondary* models only, and the
      # primary model is never evicted. `false` keeps it loaded permanently.
      # Measured peak with this setting on: 1.2 GiB for a few seconds of speech,
      # 2.4 GiB for a two-minute dictation, 3.4 GiB for a three-minute one.
      on_demand_loading = true;
    };
    output = {
      mode = "type";
      driver_order = [ "ydotool" "clipboard" ];
      fallback_to_clipboard = true;
    };

    # The spoken stop word: say "submit" as the last words before you release the
    # key, and voxtype strips it out of the text and presses Return instead, which
    # is what hands the line to the app (Enter in the OpenCode prompt). The trigger
    # is the literal word at end of text, so `submit` in the middle of a sentence
    # is left alone. Releasing the key is what ends the recording; saying the word
    # first is what makes it end at the right place.
    text.smart_auto_submit = true;

    # Leave the OSD on (it is on by default) and name the frontend nixpkgs
    # actually builds. The value alone is not enough: the daemon supervises the
    # plain `voxtype-osd` dispatcher and starts it without `--config`, so the
    # dispatcher falls back to its own default (the GTK4 frontend, which nixpkgs
    # does not build) and logs a fallback warning on every start. The preference
    # reaches it through VOXTYPE_OSD_FRONTEND on the unit below.
    osd = {
      enabled = true;
      frontend = "quickshell";
    };
  };
in
{
  programs.ydotool.enable = true;
  users.users.${username} = {
    # `ydotool` to type the transcript at the cursor, `input` so the daemon can
    # read /dev/input/event* for the push-to-talk hotkey. Takes effect on the
    # next login, which is also when the user service restarts.
    extraGroups = [
      "ydotool"
      "input"
    ];
    packages = [
      voxtype
      # Still useful as a hands-free fallback (press to start, press to stop),
      # and it is what a shortcut key bound in System Settings points at.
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
    after = [ "graphical-session.target" "pipewire.service" ];
    unitConfig.ConditionUser = username;
    path = [ pkgs.ydotool pkgs.wl-clipboard voxtype pkgs.quickshell ];
    environment.YDOTOOL_SOCKET = "/run/ydotoold/socket";
    # The Quickshell launcher looks for shell.qml in this order: --qml-path,
    # VOXTYPE_OSD_QML_PATH, $XDG_DATA_HOME/voxtype/quickshell/, /usr/share/...
    # Pointing it at the store keeps the panel working across reboots.
    # `voxtype` is on PATH as well so the panel's `voxtype-audio-bridge` sidecar,
    # which feeds it the live waveform, resolves from the same package.
    environment.VOXTYPE_OSD_QML_PATH = "${voxtypeOsdQml}";
    # Tells the `voxtype-osd` dispatcher the same thing the `[osd] frontend`
    # setting says, in the one place the supervisor actually passes it.
    environment.VOXTYPE_OSD_FRONTEND = "quickshell";
    serviceConfig = {
      ExecStart = "${voxtype}/bin/voxtype --config ${dictationConfig}";
      Restart = "on-failure";
      RestartSec = "3s";
    };
  };
}
