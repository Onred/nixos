{ pkgs, username, ... }:

{
  imports = [
    ./strata.nix
    ./opencode.nix
    ./dictation.nix
  ];

  users.users.${username}.packages = [
    pkgs.nvchecker
    pkgs.skopeo
  ];
}
