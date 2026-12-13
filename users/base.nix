# based on https://github.com/danieldk/nix-home/blob/master/cfg/base-unix.nix
{ pkgs, username ? "awright", ... }:

{
  imports = [
    #../programs/emacs.nix
    ../programs/neovim.nix
    ../programs/python.nix
    ../programs/vscode.nix
    ../programs/windsurf.nix
  ];

  # Use the username parameter passed from flake.nix
  home.username = username;

  # Set home directory based on username and OS
  home.homeDirectory =
    if pkgs.stdenv.isLinux
    then "/home/${username}"
    else "/Users/${username}";

  home.packages = with pkgs; [
    # Basic utilities
    ripgrep
    unzip
    git
    fzf
    colordiff
    tree

    # Network utilities
    mtr
    netcat
    nettools
    wget

    # system tools
    htop
    bottom
    #ncdu - TODO only install on linux devices
    restic
    fastfetch

    # Other utils
    ispell

    # Rust CLI Tools
    #exa -- currently broken?
    tokei
    fd

    # Development
    tmux
    jq
    shellcheck
    git-crypt
    pre-commit

    # Languages
    # nix
    nixpkgs-fmt
    # go
    go
    golangci-lint
    # jsonnet
    jsonnet
    jsonnet-bundler
    # terraform / opentofu
    terraform-ls
    opentofu

    # Infrastructure / provisioning
    ansible
    _1password-cli

    # Need this for coc vim plugin
    nodejs
  ];

  programs.fzf = {
    enable = true;
    enableZshIntegration = true;
  };

  programs.direnv = {
    enable = true;
    enableZshIntegration = true;
    nix-direnv.enable = true;
    package = pkgs.direnv.overrideAttrs (_: {
      doCheck = false;
      doInstallCheck = false;
    });
  };

  # Scripts in ./bin directory
  home.file."bin/free-some-space".source = ../bin/free-some-space.sh;
  home.file."bin/pomodoro".source = ../bin/pomodoro.sh;
  home.file."bin/ff-personal".source = ../bin/ff-personal.sh;
  home.file."bin/ff-work".source = ../bin/ff-work.sh;

  # default git ignores
  programs.git = {
    ignores = [
      # Git credential file
      ".gitconfig.local"
      # Folder view configuration files
      ".DS_Store"
      "Desktop.ini"
      # Thumbnail cache files
      "._*"
      "*~"
      "Thumbs.db"
      # Files that might appear on external disks
      ".Spotlight-V100"
      ".Trashes"
      # Compiled Python files
      "*.pyc"
      ".mypy_cache/"
      # npm & bower
      "bower_components"
      "node_modules"
      "npm-debug.log"
      # IDEs stuff
      ".idea"
      # haskell
      ".o"
    ];
  };
}
