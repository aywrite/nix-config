{ config, lib, pkgs, ... }:

let
  # 1Password SSH agent socket. Personal devices only - the work profile
  # (awright-cg.nix) must never load this.
  onePasswordAgent =
    if pkgs.stdenv.isDarwin
    then "$HOME/Library/Group Containers/2BUA8C4S2C.com.1password/t/agent.sock"
    else "$HOME/.1password/agent.sock";
in
{
  imports = [
    ../users/base.nix
    ../programs/bash.nix
    #../programs/tmux/default.nix
  ];

  home.packages = with pkgs; [
    # other
    #firefox
    cointop

    # kubernetes
    kubectl
    kubernetes-helm
    kustomize
    minikube
  ];

  home.sessionVariables = {
    #BROWSER = "ff-personal";
  };

  # ---------------------------------------------------------------------------
  # SSH agent routing.
  #
  # Two agents are in play on personal devices:
  #   - gpg-agent (YubiKey-backed keys) -> SSH_AUTH_SOCK, exported in the zshrc
  #   - 1Password SSH agent             -> machines listed in private.d
  #
  # This repo is public, so the machines are in programs/ssh/homelab, under
  # git-crypt. Only this profile installs them, into ~/.ssh/private.d. Without
  # the key that folder stays empty, ssh ignores the line, and everything uses
  # the YubiKey.
  #
  # ssh_config is FIRST-MATCH-WINS per keyword, and includes are emitted before
  # everything else. So a private file wins for the hosts it names, and all
  # others fall through to "*" below.
  #
  # Do NOT give the "*" block the 1Password IdentityAgent - that would hijack
  # every connection (GitHub included) and stop the YubiKey being offered.
  # ---------------------------------------------------------------------------
  programs.ssh = {
    enable = true;

    # The old implicit "Host *" defaults are opt-out now. Disabled here so the
    # catch-all below is the single place the global block is defined - the
    # defaults are reproduced verbatim in it, so behaviour is unchanged.
    enableDefaultConfig = false;

    includes = [ "~/.ssh/private.d/*.conf" ];

    settings = {
      # Everything else keeps using gpg-agent (YubiKey) via the environment.
      # Emitted last by the module, so it only ever acts as a fallback.
      "*" = {
        IdentityAgent = "SSH_AUTH_SOCK";

        # Previously supplied implicitly by enableDefaultConfig.
        ForwardAgent = false;
        AddKeysToAgent = "no";
        Compression = false;
        ServerAliveInterval = 0;
        ServerAliveCountMax = 3;
        HashKnownHosts = false;
        UserKnownHostsFile = "~/.ssh/known_hosts";
        ControlMaster = "no";
        ControlPath = "~/.ssh/master-%r@%n:%p";
        ControlPersist = "no";
      };
    };
  };

  # Copied, not linked, and only when decrypted. ssh stops working for EVERY
  # host if it includes a file it can't parse, so a link would break it - and
  # git over ssh with it - the moment the repo was locked again.
  home.activation.homelabSsh = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    src="$HOME/.config/nixpkgs/programs/ssh/homelab"
    dest="$HOME/.ssh/private.d"
    run mkdir -p -m 700 "$dest"
    for f in homelab.conf proxmox-nodes.pub proxmox-vms.pub; do
      if [ -r "$src/$f" ] && ! head -c 10 "$src/$f" | ${pkgs.gnugrep}/bin/grep -qa GITCRYPT; then
        run install -m 600 "$src/$f" "$dest/$f"
      else
        echo "homelab ssh: $f is still encrypted, so leaving ~/.ssh/private.d as it is (git-crypt unlock)"
      fi
    done
    run ln -sfn "${onePasswordAgent}" "$dest/1password.sock"
  '';

  programs.git = {
    enable = true;
    signing.key = "0x46BAAEE2AFADB938";
    signing.signByDefault = false;
    settings = {
      user = {
        email = "andrew.wright502@gmail.com";
        name = "awright";
      };
      url = {
        "git@github.com:" = {
          insteadOf = "https://github.com/";
        };
      };
    };
  };
}
