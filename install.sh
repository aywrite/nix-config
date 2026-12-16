#!/usr/bin/env bash
#
# Bootstrap a machine from nothing to a working home-manager setup.
#
#   curl -L https://raw.githubusercontent.com/aywrite/nix-config/master/install.sh | bash
#
# or, from a clone:
#
#   ./install.sh
#
# Environment overrides:
#   NIX_CONFIG_REF     git ref to check out            (default: master)
#   NIX_CONFIG_TARGET  homeConfigurations entry to use (default: auto-detect)
#   NIX_CONFIG_DIR     where the repo lives            (default: ~/.config/nixpkgs)
#   NIX_CONFIG_REPO    clone URL
#
# Testing a branch before merging it:
#   NIX_CONFIG_REF=new-mac ./install.sh
#
# This is verified end to end against a throwaway Ubuntu VM — see README
# "Testing the bootstrap". It must stay non-interactive: anything that prompts
# will hang that test, and will equally hang a real unattended provision.
set -euo pipefail

NIX_CONFIG_REPO="${NIX_CONFIG_REPO:-https://github.com/aywrite/nix-config}"
NIX_CONFIG_REF="${NIX_CONFIG_REF:-master}"
NIX_CONFIG_DIR="${NIX_CONFIG_DIR:-$HOME/.config/nixpkgs}"

log()  { echo "==> $*"; }
warn() { echo "!!  $*" >&2; }
die()  { echo "!!  $*" >&2; exit 1; }

command_exists() { command -v "$1" >/dev/null 2>&1; }

# Make nix visible in THIS shell, whichever installer flavour was used.
# A multi-user (daemon) install puts its profile script somewhere completely
# different from a single-user install; sourcing only the single-user path is
# why a fresh multi-user machine can "install nix" and then not find it.
load_nix_env() {
  local f
  for f in \
    "/nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh" \
    "$HOME/.nix-profile/etc/profile.d/nix.sh" \
    "/etc/profile.d/nix.sh"
  do
    if [ -e "$f" ]; then
      # shellcheck disable=SC1090
      . "$f"
      return 0
    fi
  done
  return 1
}

# ---------------------------------------------------------------------------
# Which configuration should this machine use?
# ---------------------------------------------------------------------------
detect_target() {
  case "$(uname -s):$(uname -m)" in
    Darwin:arm64) echo "awright-personal-mbp" ;;
    Linux:x86_64)
      # WSL announces itself here; a bare VM or server does not.
      if grep -qi microsoft /proc/version 2>/dev/null; then
        echo "awright-wsl"
      else
        echo "awright-vm"
      fi
      ;;
    *) return 1 ;;
  esac
}

NIX_CONFIG_TARGET="${NIX_CONFIG_TARGET:-$(detect_target || true)}"
[ -n "$NIX_CONFIG_TARGET" ] || die "no configuration for $(uname -s)/$(uname -m); set NIX_CONFIG_TARGET"

log "repo:   ${NIX_CONFIG_REPO}"
log "ref:    ${NIX_CONFIG_REF}"
log "target: ${NIX_CONFIG_TARGET}"

# ---------------------------------------------------------------------------
# 1. Get the config onto the machine, at the requested ref.
# ---------------------------------------------------------------------------
if [ ! -d "${NIX_CONFIG_DIR}/.git" ]; then
  log "Cloning ${NIX_CONFIG_REPO} (${NIX_CONFIG_REF})..."
  mkdir -p "$(dirname "${NIX_CONFIG_DIR}")"
  # --branch accepts a branch OR a tag. The old version cloned the default
  # branch unconditionally, so there was no way to try a branch before merging
  # it — the exact thing a bootstrap script needs to support.
  git clone --branch "${NIX_CONFIG_REF}" "${NIX_CONFIG_REPO}" "${NIX_CONFIG_DIR}"
else
  log "Config already present at ${NIX_CONFIG_DIR}"
  # Only move an existing checkout if it is clean. Silently discarding someone's
  # local edits would be worse than stopping.
  if [ -n "$(git -C "${NIX_CONFIG_DIR}" status --porcelain)" ]; then
    warn "working tree is dirty; leaving it on its current ref"
  else
    current="$(git -C "${NIX_CONFIG_DIR}" rev-parse --abbrev-ref HEAD)"
    if [ "$current" != "${NIX_CONFIG_REF}" ]; then
      log "Switching ${current} -> ${NIX_CONFIG_REF}"
      git -C "${NIX_CONFIG_DIR}" fetch --quiet origin "${NIX_CONFIG_REF}"
      git -C "${NIX_CONFIG_DIR}" checkout --quiet "${NIX_CONFIG_REF}"
      git -C "${NIX_CONFIG_DIR}" reset --hard --quiet "origin/${NIX_CONFIG_REF}"
    fi
  fi
fi

# Convenience shortcut, kept because it is muscle memory: `cd ~/nix-home`.
# Nothing in the config depends on it.
if [ ! -e "$HOME/nix-home" ]; then
  ln -s "${NIX_CONFIG_DIR}" "$HOME/nix-home"
  log "Linked ~/nix-home -> ${NIX_CONFIG_DIR}"
fi

# ---------------------------------------------------------------------------
# 2. Install Nix if absent.
# ---------------------------------------------------------------------------
if ! command_exists nix && ! load_nix_env 2>/dev/null; then
  log "Installing Nix..."
  # Piped into `sh -s`, NOT `sh <(...)`: process substitution is a bashism that
  # fails under `sh`, and this script may itself be piped from curl.
  #
  # `--daemon --yes` is what keeps it non-interactive. With no explicit choice
  # the installer stops to ask single- vs multi-user, which hangs any
  # unattended run. Requires passwordless sudo.
  curl --proto '=https' --tlsv1.2 -sSfL https://nixos.org/nix/install \
    | sh -s -- --daemon --yes
  load_nix_env || die "nix installed but no profile script found to source"
else
  log "Nix is already installed"
  load_nix_env || true
fi

command_exists nix || die "nix is still not on PATH"
log "nix: $(nix --version)"

# ---------------------------------------------------------------------------
# 3. Enable flakes.
# ---------------------------------------------------------------------------
# This config IS a flake, so nix cannot evaluate it without these features.
log "Configuring Nix flakes..."
mkdir -p "$HOME/.config/nix"
if ! grep -qs "experimental-features" "$HOME/.config/nix/nix.conf"; then
  echo "experimental-features = nix-command flakes" >> "$HOME/.config/nix/nix.conf"
  log "Enabled flakes in ~/.config/nix/nix.conf"
else
  log "Flakes already enabled"
fi

# ---------------------------------------------------------------------------
# 4. Build and activate the configuration.
# ---------------------------------------------------------------------------
# Built straight from the flake rather than installing the home-manager CLI
# from a channel first. The old version added a nix-channel, derived the
# release string from `<nixpkgs>`, then ran `nix-shell '<home-manager>' -A
# install`: three channel-era mechanisms layered underneath a flake config,
# and a version-skew risk, because the CLI's home-manager could differ from
# the one flake.lock pins.
#
# activationPackage uses exactly the home-manager in flake.lock. The
# `home-manager` CLI arrives afterwards via programs.home-manager.enable.
cd "${NIX_CONFIG_DIR}"

log "Building homeConfigurations.${NIX_CONFIG_TARGET}..."
ACTIVATION="$(nix build --no-link --print-out-paths \
  ".#homeConfigurations.${NIX_CONFIG_TARGET}.activationPackage")"
[ -n "$ACTIVATION" ] || die "build produced no output path"

# A fresh machine already has dotfiles home-manager wants to own: every new
# Ubuntu user gets ~/.bashrc and ~/.profile from /etc/skel. home-manager will
# not clobber files it did not create, so the first activation stops dead:
#
#   Existing file '/home/awright/.bashrc' would be clobbered
#
# Move them aside instead (~/.bashrc.pre-nix), which is what `home-manager
# switch -b` does; the activation script reads the extension from this
# variable. An existing backup is never overwritten — activation fails rather
# than destroy one — and a re-run on a configured machine has nothing to back
# up, since those paths are home-manager's links by then.
log "Activating..."
HOME_MANAGER_BACKUP_EXT="${HOME_MANAGER_BACKUP_EXT:-pre-nix}" "${ACTIVATION}/activate"

# ---------------------------------------------------------------------------
# 5. Verify, rather than assume.
# ---------------------------------------------------------------------------
log "Verifying..."
[ -d "$HOME/.nix-profile/bin" ] || die "activation ran but ~/.nix-profile/bin is missing"
log "home-manager profile present"

echo
log "Done. ${NIX_CONFIG_TARGET} is active."
echo
echo "    Open a new shell, then update with:"
echo "      home-manager switch --flake ${NIX_CONFIG_DIR}#${NIX_CONFIG_TARGET}"
