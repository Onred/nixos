{
  description = "Onred's NixOS configuration";

  inputs = {
    nixpkgs.url = "nixpkgs/nixos-26.11";
    unstable.url = "nixpkgs/nixos-unstable";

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

  outputs = inputs: {
    nixosConfigurations.nixos = inputs.nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";

      specialArgs = {
        inherit inputs;
        username = "onred";
        fullName = "Onred";
        hostName = "nixos";
      };

      modules = [
        inputs.lanzaboote.nixosModules.lanzaboote
        ./configuration.nix
      ];
    };
  };
}
