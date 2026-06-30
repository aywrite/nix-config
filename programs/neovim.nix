{ pkgs, ... }:
let
  customPlugins = pkgs.callPackage ./vim/plugins.nix { };
  vimRC = builtins.readFile ./vim/vimrc;
in
{
  xdg.configFile."nvim/coc-settings.json".source = ../programs/vim/coc-settings.json;

  programs.neovim = {
    enable = true;

    # aliases
    viAlias = true;
    vimAlias = true;

    withPython3 = true;

    extraConfig = vimRC;
    plugins = with pkgs.vimPlugins // customPlugins; [
      windsurf-vim
      fzf-vim
      coc-nvim
      fzf-wrapper
      vim-rooter
      vim-test
      vim-tmux-navigator
      vim-dispatch
      vim-fugitive
      vim-surround
      ale
      LanguageClient-neovim
      # vimwiki is interfering with tab completion in markdown files
      # fix keymapping before re-enabling
      #vimwiki
      vim-gitgutter
      # --- Theme ---
      vim-airline
      vim-airline-themes
      vim-colors-solarized
      # --- language specific plugins ---
      #vim-graphql
      #vim-haskell-indent
      #vim-prometheus
      Jenkinsfile-vim-syntax
      #arcanist
      thrift
      rust-vim
      typescript-vim
      vim-beancount
      vim-go
      vim-javascript
      vim-ledger
      vim-nix
      vim-puppet
      vim-terraform
      vim-toml
      vim-jsonnet
    ];
  };
}
