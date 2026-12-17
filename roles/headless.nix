# Headless role: servers, VMs, containers — anything with no display.
#
# Same core as the laptop roles (zsh, rust, gpg) but deliberately WITHOUT:
#   - alacritty, which is a GUI terminal emulator
#   - fonts and fontconfig, which only matter to something that renders text
#   - yubikey-personalization, which is for a physically attached key
#
# Those are not merely unused on a headless box — they pull a large closure and
# make a build failure on a server look like a font problem. Keeping this role
# thin is the point.
#
# Used by the `awright-vm` configuration in flake.nix.
{ config, lib, pkgs, ... }:

{
  imports = [
    ./common.nix
    ../programs/zsh.nix
    ../programs/rust.nix
    ../programs/gpg.nix
  ];

  # Stated explicitly rather than inherited: with no display, a GUI pinentry
  # hangs with no visible error, so this must not silently follow a future
  # change to the default in common.nix.
  role.pinentryProgram = "${pkgs.pinentry-curses}/bin/pinentry-curses";

  nixpkgs.config.allowUnfree = true;

  home.packages = with pkgs; [
    # Deliberately minimal. users/base.nix already provides the general CLI
    # toolkit; anything added here should be something a headless box
    # specifically needs.
  ];

  home.sessionVariables = {
    EDITOR = "nvim";
    # No TERMINAL: there is no terminal emulator to launch.
  };

  # The personal user rewrites https://github.com/ to SSH, which suits a
  # laptop with the 1Password agent. A headless box has no GitHub key, so the
  # rewrite turns every fetch of a public repo — including `git pull` of this
  # config before a `home-manager switch` — into an SSH auth failure. Fetch over
  # HTTPS here; push still goes over SSH if a key is ever forwarded.
  programs.git.settings.url = lib.mkForce {
    "git@github.com:".pushInsteadOf = "https://github.com/";
  };
}
