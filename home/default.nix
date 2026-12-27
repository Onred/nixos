{ username, ... }:

{
  imports = [
    ./git.nix
    ./codex
  ];

  home = {
    inherit username;
    homeDirectory = "/home/${username}";
    stateVersion = "26.11";
  };
}
