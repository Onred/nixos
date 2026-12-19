{
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  services.pipewire.extraConfig.pipewire."50-evo4-stereo-sink" = {
    "context.modules" = [
      {
        # Remap one stereo pair; no multi-device combine scheduling is needed.
        name = "libpipewire-module-loopback";
        args = {
          "node.description" = "Audient EVO 4";
          "capture.props" = {
            "node.name" = "evo4_stereo";
            "media.class" = "Audio/Sink";
            "audio.position" = [
              "FL"
              "FR"
            ];
            "priority.session" = 2000;
          };
          "playback.props" = {
            "node.name" = "output.evo4_stereo";
            "target.object" = "alsa_output.usb-Audient_EVO4-00.pro-output-0";
            "audio.position" = [
              "AUX0"
              "AUX1"
            ];
            "stream.dont-remix" = true;
            "node.passive" = true;
          };
        };
      }
    ];
  };

  services.pipewire.extraConfig.pipewire."60-minimum-quantum" = {
    "context.properties" = {
      "default.clock.min-quantum" = 256;
    };
  };

  services.pipewire.wireplumber.extraConfig."50-evo4-pro-audio" = {
    "monitor.alsa.rules" = [
      {
        matches = [
          { "node.name" = "~alsa_output.usb-Audient_EVO4.*"; }
          { "node.name" = "~alsa_input.usb-Audient_EVO4.*"; }
        ];
        actions.update-props = {
          # IRQ scheduling resyncs when EVO4 capture/playback reopen with different periods.
          "api.alsa.disable-tsched" = false;
          # Keep the EVO4 open: playback restarts otherwise cause prolonged popping.
          "session.suspend-timeout-seconds" = 0;
          "node.pause-on-idle" = false;
        };
      }
      {
        matches = [
          {
            "device.name" = "~alsa_card.usb-Audient_EVO4.*";
          }
        ];
        actions.update-props = {
          "device.profile" = "pro-audio";
          "device.nick" = "Audient EVO 4";
        };
      }
    ];
  };
}
