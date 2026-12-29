{ username, ... }:

{
  imports = [
    ./git.nix
    ./codex
    ./looking-glass.nix
    ./opencode.nix
  ];

  home = {
    inherit username;
    homeDirectory = "/home/${username}";
    stateVersion = "26.11";
  };
}
