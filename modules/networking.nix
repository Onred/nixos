{ hostName, ... }:

let
  lan = "enp6s0";
in
{
  networking = {
    inherit hostName;
    networkmanager.enable = true;
    networkmanager.settings = {
      # Avoid a second wired profile before Home is loaded on first boot.
      main.no-auto-default = "interface-name:${lan}";
      # NetworkManager uses bit 64 for Wake-on-LAN magic packets.
      connection."ethernet.wake-on-lan" = 64;
    };

    networkmanager.ensureProfiles.profiles = {
      Home = {
        connection = {
          id = "Home";
          type = "ethernet";
          interface-name = lan;
        };
        ethernet.cloned-mac-address = "permanent";
      };

      # UniFi routes this MAC through the Seattle VPN on the default LAN.
      Seattle = {
        connection = {
          id = "NordVPN Dedicated IP (Seattle)";
          type = "ethernet";
          interface-name = lan;
          autoconnect = false;
        };
        ethernet.cloned-mac-address = "02:00:00:00:02:06";
        ipv6.method = "disabled";
      };

      vpn-vm-bridge = {
        connection = {
          id = "vpn-vm-bridge";
          type = "bridge";
          interface-name = "br-vpn";
          autoconnect-ports = 1;
        };
        bridge.stp = false;
        ipv4.method = "disabled";
        ipv6.method = "disabled";
      };

      vpn-vm-vlan = {
        connection = {
          id = "vpn-vm-vlan";
          type = "vlan";
          controller = "br-vpn";
          port-type = "bridge";
        };
        ethernet.cloned-mac-address = "02:00:00:00:03:01";
        vlan = {
          id = 3;
          parent = lan;
        };
      };
    };

    firewall.extraCommands = ''
      ip46tables -I nixos-fw 1 -i br-vpn -j nixos-fw-refuse
    '';
  };
}
