{ pkgs, ... }:
let
  extras = [
    ./shell/bashrc
  ];
  extraInitExtra = builtins.foldl' (soFar: new: soFar + "\n" + builtins.readFile new) "" extras;
in
{
  programs.bash = {
    enable = true;
    initExtra = ''
      # https://github.com/NixOS/nixpkgs/issues/57957#issuecomment-478125749
      # Fixes issue with cannot set locale
      export LOCALE_ARCHIVE=/usr/lib/locale/locale-archive
    '' + extraInitExtra;
    # Only a single-user Nix install ships nix.sh in the profile. A multi-user
    # (--daemon) install, which install.sh does, hooks /etc/bash.bashrc instead.
    profileExtra = ''
      if [ -e "$HOME/.nix-profile/etc/profile.d/nix.sh" ]; then
        . "$HOME/.nix-profile/etc/profile.d/nix.sh"
      fi
    '';
  };
}
