{ config, lib, pkgs, username ? "awright", ... }:

with lib;

{
  options.role = {
    username = mkOption {
      type = types.str;
      default = username;
      description = "Username for the current profile";
    };

    isWSL = mkOption {
      type = types.bool;
      default = false;
      description = "Whether the system is running under WSL";
    };

    pinentryProgram = mkOption {
      type = types.str;
      # nixpkgs 26.05 REMOVED the bare `pinentry` attribute in favour of
      # explicit variants ("'pinentry' has been removed. Pick an appropriate
      # variant like 'pinentry-curses' or 'pinentry-gnome3'"). This default is
      # forced by programs/gpg.nix on every role, so the old value broke
      # evaluation for any role that did not override it.
      #
      # curses is the right default: it works everywhere including headless
      # boxes, where a GUI pinentry would simply hang with no visible error.
      # Roles with a display override it (see darwin-laptop.nix).
      default = "${pkgs.pinentry-curses}/bin/pinentry-curses";
      description = "The pinentry program to use for GPG";
    };

    extraShellFiles = mkOption {
      type = types.listOf types.path;
      default = [ ];
      description = ''
        Extra shell files concatenated into the zsh init, after the shared
        ones in programs/shell.

        Use this for anything that must NOT reach every profile. The shared
        files are pulled in by programs/zsh.nix, which every role imports, so
        anything put there lands on personal AND work machines alike.
      '';
      example = literalExpression "[ ../programs/shell/shell_exports_work ]";
    };

    runtimeShellFiles = mkOption {
      type = types.listOf types.str;
      default = [ ];
      description = ''
        Shell files sourced at shell STARTUP rather than read at build time.

        Use this for anything under git-crypt. A build-time file is pulled in
        with builtins.readFile, and a locked git-crypt file is binary - readFile
        then fails with "cannot be represented as a Nix string", which
        builtins.tryEval cannot catch. Encrypting a build-time file would
        therefore make the whole config unbuildable without the key.

        Sourced files are checked at runtime instead: unreadable or still
        encrypted means the file is skipped and the shell carries on without
        those exports.

        These are literal shell strings, not Nix paths, so they are NOT copied
        into the world-readable Nix store. Use $HOME rather than a hardcoded
        username - profiles do not share one.
      '';
      example = literalExpression ''[ "$HOME/.config/nixpkgs/programs/shell/shell_exports_work" ]'';
    };
  };
}
