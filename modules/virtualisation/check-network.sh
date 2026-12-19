#!/usr/bin/env bash
[[ $1 == work && $2 == prepare && $3 == begin ]] || exit 0
valid=$(xmllint --nonet --xpath '
  boolean(/domain/devices/interface) and
  not(/domain/devices/interface[not(@type="bridge" and source/@bridge="br-vpn")])
' -) || exit 1
if [[ $valid != true ]]; then
  echo "work requires a network adapter and every adapter must use br-vpn (VLAN 3)." >&2
  exit 1
fi
