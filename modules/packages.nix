{
  pkgs,
  inputs,
  username,
  ...
}:

let
  unstable = inputs.unstable.legacyPackages.${pkgs.stdenv.hostPlatform.system};
  codex = inputs.codex.packages.${pkgs.stdenv.hostPlatform.system}.default;
in
{
  programs.direnv.enable = true;
  programs.chromium.enable = true;
  programs.firefox.enable = true;
  programs.localsend = {
    enable = true;
    openFirewall = true;
  };
  programs.nix-ld.enable = true;
  programs.appimage = {
    enable = true;
    binfmt = true;
  };

  users.users.${username}.packages = with pkgs; [
    alacritty
    unstable.bitwarden-desktop
    chromium
    discord
    drawy
    gearlever
    libreoffice-qt6
    pavucontrol
    vscode
    btop
    fastfetch
    neovim
    codex
  ];

  environment.systemPackages = with pkgs; [
    gh
    git
    jq
    nh
    pciutils
    sbctl
    tree
    usbutils
    vim
    wget
  ];

  fonts = {
    packages = with pkgs; [
      nerd-fonts.jetbrains-mono
      inter
    ];
    fontconfig.defaultFonts.sansSerif = [
      "Inter"
      "Noto Sans"
    ];
  };
}
