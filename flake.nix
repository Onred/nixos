{
  description = "Onred's NixOS configuration";

  inputs = {
    nixpkgs.url = "nixpkgs/nixos-26.11";
    unstable.url = "nixpkgs/nixos-unstable";

    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    lanzaboote = {
      url = "github:nix-community/lanzaboote/v1.2.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Nixpkgs PR #589479, until our channel ships Looking Glass B8.
    looking-glass = {
      url = "github:NixOS/nixpkgs/a304a0e1d9d7359fa40f96618691d1e2774b0ca3";
      flake = false;
    };

    codex = {
      url = "github:sadjow/codex-cli-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = inputs:
    let
      system = "x86_64-linux";
      identity = {
        username = "onred";
        fullName = "Onred";
        hostName = "nixos";
      };
    in
    {
      homeConfigurations.${identity.username} = inputs.home-manager.lib.homeManagerConfiguration {
        pkgs = inputs.nixpkgs.legacyPackages.${system};
        extraSpecialArgs = identity;
        modules = [ ./home ];
      };

      nixosConfigurations.${identity.hostName} = inputs.nixpkgs.lib.nixosSystem {
        inherit system;
        specialArgs = identity // { inherit inputs; };

        modules = [
          inputs.lanzaboote.nixosModules.lanzaboote
          ./configuration.nix
        ];
      };
    };
}
