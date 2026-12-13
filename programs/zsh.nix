{ config, lib, pkgs, ... }:
let
  # this idea is from https://github.com/BrianHicks/dotfiles.nix/blob/master/dotfiles/zsh.nix
  #
  # Shell config is layered, in this order, so later layers win on any
  # conflicting export:
  #   1. common  - the files below, shared by every profile
  #   2. profile - role.extraShellFiles, read at build time (plaintext only)
  #   3. runtime - role.runtimeShellFiles, sourced at startup (git-crypt safe)
  #
  # These are SHARED. Every role imports this module, so anything added here
  # lands on personal AND work machines alike. Profile-specific exports belong
  # in role.extraShellFiles / role.runtimeShellFiles - see roles/common.nix.
  extras = [
    ./shell/zshrc
    ./shell/shell_exports
    ./shell/shell_aliases
    ./shell/shell_functions
  ] ++ config.role.extraShellFiles;
  extraInitExtra = builtins.foldl' (soFar: new: soFar + "\n" + builtins.readFile new) "" extras;

  # Layer 3. Sourced at startup, never read at build time, so these can live
  # under git-crypt. A locked git-crypt file is binary and begins with a NUL
  # byte followed by "GITCRYPT" - detect that and skip, so a missing key costs
  # you these exports rather than a broken shell.
  runtimeShellInit = lib.optionalString (config.role.runtimeShellFiles != [ ]) ''

    # Profile-specific shell files, sourced at runtime (may be git-crypt encrypted)
    for __hm_shell_file in ${lib.concatStringsSep " " (map (f: ''"${f}"'') config.role.runtimeShellFiles)}; do
      [ -r "$__hm_shell_file" ] || continue
      if LC_ALL=C head -c 16 "$__hm_shell_file" 2>/dev/null | grep -qa GITCRYPT; then
        continue
      fi
      source "$__hm_shell_file"
    done
    unset __hm_shell_file
  '';
in
{
  home.file.".zsh-themes" = {
    source = ./shell/zsh-themes;
    recursive = true;
  };
  # .zshenv
  programs.zsh = {
    enable = true;
    autosuggestion.enable = true;
    enableCompletion = true;
    history = {
      ignoreDups = true;
      save = 100000;
      size = 100000;
    };
    shellAliases = {
      cls = "clear";
    };

    initContent = ''
      # Display red dots while waiting for completion
      COMPLETION_WAITING_DOTS="true"
    '' + extraInitExtra + runtimeShellInit;
    oh-my-zsh = {
      enable = true;
      theme = "pure-space";
      # Absolute path, not "$HOME/...": home-manager writes this into .zshrc
      # single-quoted, so a shell variable is never expanded and oh-my-zsh
      # looks for a literal '$HOME/.zsh-themes/' directory - which fails with
      # "theme 'pure-space' not found". config.home.homeDirectory keeps this
      # profile-aware (/Users/awright vs /Users/andrew.w).
      custom = "${config.home.homeDirectory}/.zsh-themes";
      plugins = [
        "git"
      ];
    };

    plugins = [
      {
        name = "zsh-syntax-highlighting";
        src = pkgs.fetchFromGitHub {
          owner = "zsh-users";
          repo = "zsh-syntax-highlighting";
          rev = "0.8.0";
          sha256 = "1yl8zdip1z9inp280sfa5byjbf2vqh2iazsycar987khjsi5d5w8";
        };
      }
    ];
  };
}
