{
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  # ALSA HiFi splits the EVO 4 into stereo output, mono mics and loopback.
  # Keep the physical streams open to prevent popping when clients reconnect.
  services.pipewire.wireplumber.extraConfig."50-evo4" = {
    "monitor.alsa.rules" = [
      {
        matches = [ { "alsa.card_name" = "EVO4"; } ];
        actions.update-props = {
          "session.suspend-timeout-seconds" = 0;
        };
      }
    ];
  };
}
