{
  description = "Onred's NixOS configuration";

  inputs = {
    nixpkgs.url = "nixpkgs/nixos-26.11";

    codex = {
      url = "github:sadjow/codex-cli-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    impermanence = {
      url = "github:nix-community/impermanence";
      inputs.nixpkgs.follows = ""; # Remove unneeded dev dependency
      inputs.home-manager.follows = ""; # Remove unneeded dev dependency
    };
  };

  outputs = inputs: {
    packages.x86_64-linux.prepare-disk =
      let
        pkgs = inputs.nixpkgs.legacyPackages.x86_64-linux;
      in
      pkgs.writeShellApplication {
        name = "prepare-disk";
        runtimeInputs = with pkgs; [
          btrfs-progs
          coreutils
          cryptsetup
          dosfstools
          gptfdisk
          systemd
          util-linux
        ];
        text = builtins.readFile ./scripts/prepare-disk.sh;
      };

    nixosConfigurations.nixos = inputs.nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";

      specialArgs = {
        inherit inputs;
        username = "onred";
        fullName = "Onred";
        hostName = "nixos";
      };

      modules = [ ./configuration.nix ];
    };
  };
}
