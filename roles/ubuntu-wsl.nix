{ config, lib, pkgs, attrsets, ... }:

{
  imports = [
    ./common.nix
    ../programs/zsh.nix
    ../programs/rust.nix
    ../programs/gpg.nix
  ];

  # Set WSL-specific configuration
  role.isWSL = true;

  # TODO where to put this
  nixpkgs.config.allowUnfree = true;

  home.packages = with pkgs; [
    # fonts
    fira-code
    fira-code-symbols
    gelasio
    noto-fonts
    noto-fonts-cjk-sans
    noto-fonts-color-emoji
    source-code-pro

    # other
    # `pinentry` (the bare attribute) was removed in nixpkgs 26.05; it must now
    # be a specific variant. curses suits WSL, where GPG prompts land in the
    # terminal rather than a graphical dialog.
    pinentry-curses
    yubikey-personalization
  ];
  # TODO move this to user?
  fonts.fontconfig.enable = true;



  programs.alacritty = {
    enable = true;
    settings = lib.attrsets.recursiveUpdate (import ../programs/alacritty.nix) {
      shell.program = "zsh";
    };
  };

  # Environment
  home.sessionVariables = {
    EDITOR = "nvim";
    TERMINAL = "alacritty";
  };
}
