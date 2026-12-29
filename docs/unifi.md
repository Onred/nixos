# UniFi setup

The desktop switches between two wired profiles in Plasma. Both use the
default LAN. UniFi chooses the internet route by source MAC.

| Connection | MAC | Route |
| --- | --- | --- |
| Home (automatic) | `34:5a:60:c2:aa:61` | Default WAN |
| NordVPN Dedicated IP (Seattle) | `02:00:00:00:02:06` | Seattle VPN |
| Work VM uplink | `02:00:00:00:03:01` | VLAN 3 (USA) |

## Gateway and switches

1. Import the Seattle dedicated-IP WireGuard configuration on the gateway.
   Use that key only on the gateway. Running the same tunnel on the desktop
   caused intermittent timeouts.
2. Create a policy route for the Seattle desktop MAC through that VPN client.
   Leave Home on the default route. Seattle still appears on the default LAN
   in the client list.
3. Route the USA network (VLAN 3) through the VPN client. Keep the default
   LAN untagged and allow tagged VLAN 3 on the desktop port and each switch
   uplink back to the gateway.
4. Attach the work VM only to `br-vpn`. The VM has its own MAC. Routing the
   whole VLAN covers it even if the VM is recreated.

Switch profiles in Plasma and check the public IP on each. The VM should
keep its Seattle exit on either desktop profile. See [networking.nix](../modules/networking.nix)
for the host profiles and VLAN.

## Wake from iPhone

Enable Wake-on-LAN in firmware and remote access on the gateway. In Shortcuts,
add two **Get Contents of URL** actions, one for Home and one for Seattle.
Use the console ID from UniFi and substitute each desktop MAC in turn.

```text
https://api.ui.com/v1/connector/consoles/<console-id>/proxy/network/v2/api/site/default/wake-on-lan/<mac>
```

- Method `POST`, empty body
- Header `X-API-Key` with the UniFi API key
- Header `Content-Type` set to `application/json`

Keep the key private when sharing or exporting the shortcut. This endpoint
is undocumented. If it stops working, test Wake-on-LAN in the UniFi web UI
and compare its request with the shortcut.

Test after sleeping on each profile. If you replace the network adapter,
update the Home wake request with its new physical MAC.
