{
  pkgs,
  inputs,
  username,
  ...
}:

let
  codex = inputs.codex.packages.${pkgs.stdenv.hostPlatform.system}.default;
in
{
  programs.direnv.enable = true;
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
    chromium
    discord
    drawy
    gearlever
    libreoffice-qt6
    pavucontrol
    vscode
    zed-editor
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
