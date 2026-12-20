{ lib, pkgs, ... }:

let
  models = import ./models.nix;
  image = "ghcr.io/niko1221/strata:latest-cuda13";
in
{
  virtualisation.docker = {
    enable = true;
    enableOnBoot = false;
  };
  # Let Docker own its bridge address across NetworkManager reconnects.
  networking.networkmanager.unmanaged = [ "interface-name:docker0" ];

  hardware.nvidia-container-toolkit.enable = true;

  systemd.services.strata-update = {
    description = "Refresh the Strata image for the next model launch";
    startAt = "daily";
    requires = [ "docker.socket" ];
    after = [ "docker.socket" "network-online.target" ];
    wants = [ "network-online.target" ];
    serviceConfig = {
      Type = "oneshot";
      # A missed daily run can start before networking returns from suspend.
      ExecStartPre = "${pkgs.networkmanager}/bin/nm-online -q --timeout=60";
      ExecStart = "${pkgs.docker}/bin/docker pull ${image}";
    };
  };
  systemd.timers.strata-update.timerConfig.Persistent = true;

  services.llama-swap = {
    enable = true;
    listenAddress = "127.0.0.1";
    port = 8082;
    settings = {
      healthCheckTimeout = 7200;
      models.qwen-flash = {
        proxy = "http://127.0.0.1:\${PORT}";
        checkEndpoint = "/health";
        useModelName = models.qwen.serverName;
        ttl = 120;
        unloadTimeout = 150;
        cmd = ''
          ${pkgs.docker}/bin/docker run --rm --pull=missing --name strata-qwen
          --device=nvidia.com/gpu=all
          --publish 127.0.0.1:''${PORT}:8080
          --volume /var/lib/strata:/data
          --ulimit memlock=-1:-1
          --shm-size=2g
          --memory=40g --memory-swap=40g
          --stop-timeout=120
          --env FAMILY=${models.qwen.family}
          --env MODEL=${models.qwen.quant}
          --env CONTEXT=${toString models.qwen.context}
          --env PARALLEL=1
          --env VISION=off
          --env KV=int8
          --env TUNE=skip
          --env API_KEY=strata-local-only
          --env 'STRATA_SET=vram-reserve-mib=2048 resident-experts=true'
          ${image}
        '';
        cmdStop = "${pkgs.docker}/bin/docker stop --time 120 strata-qwen";
      };
    };
  };

  systemd.services.llama-swap = {
    requires = [ "docker.socket" ];
    after = [ "docker.socket" ];
    serviceConfig = {
      SupplementaryGroups = [ "docker" ];
      PrivateUsers = lib.mkForce false;
      TimeoutStopSec = "180s";
    };
  };

  systemd.tmpfiles.rules = [ "d /var/lib/strata 0750 root root -" ];
}
