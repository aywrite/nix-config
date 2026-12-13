{ config, pkgs, gws-cli, ... }:

{
  imports = [
    ../users/base.nix
    ../programs/bash.nix
    ../programs/tmux/default.nix
  ];

  home.packages = with pkgs; [
    # dev ops
    # argocd - TODO broken?
    aws-iam-authenticator
    awscli2
    (google-cloud-sdk.withExtraComponents [ google-cloud-sdk.components.gke-gcloud-auth-plugin ])
    kubectl
    kubernetes-helm
    kustomize
    minikube
    krew
    # terraform only - opentofu comes from base.nix, which every profile imports
    terraform
    sops
    glab

    # google workspace
    gws-cli.packages.${pkgs.stdenv.hostPlatform.system}.default

    # ruby
    solargraph
  ];

  home.sessionVariables = {
    BROWSER = "google-chrome-stable";
  };

  # Work-only shell exports: 1Password references for the work vault, plus the
  # rest of the work-only settings. Deliberately NOT in programs/shell/shell_exports -
  # that file is shared by every role, so anything in it also lands on the
  # personal machines.
  #
  # Sourced at runtime rather than read at build time because this file is the
  # git-crypt target: a locked git-crypt file is binary, and builtins.readFile
  # would fail unrecoverably on it. This way a clone without the key simply
  # does not get these exports.
  role.runtimeShellFiles = [ "$HOME/.config/nixpkgs/programs/shell/shell_exports_work" ];

  programs.git = {
    enable = true;
    signing.key = "0xA0D1FD637BFB4181";
    signing.signByDefault = true;
    settings = {
      user = {
        email = "andrew.w@covergenius.com";
        name = "Andrew Wright";
      };
      url = {
        "git@github.com:" = {
          insteadOf = "https://github.com/";
        };
      };
      url = {
        "git@bitbucket.com:" = {
          insteadOf = "https://bitbucket.com/";
        };
      };
      url = {
        "git@gitlab.covergenius.biz:" = {
          insteadOf = "https://gitlab.covergenius.biz";
        };
      };
    };
  };
}
