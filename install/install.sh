#!/usr/bin/env bash
set -euo pipefail

# Run from the repository root regardless of where the script was called.
cd "$(dirname "$0")/.."
./install/prepare-disk.sh "$@"

# Lanzaboote needs the signing keys when nixos-install builds the boot menu.
nix --extra-experimental-features 'nix-command flakes' shell nixpkgs#sbctl -c sbctl create-keys
mkdir -p /mnt/var/lib
cp -a /var/lib/sbctl /mnt/var/lib/

# nixos-install prompts for the root password.
env -u TMPDIR nixos-install --flake .#nixos

echo "Set the password for onred."
nixos-enter --root /mnt -c 'passwd onred'
