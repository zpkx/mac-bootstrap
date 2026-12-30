#!/usr/bin/env zsh
set -euo pipefail

SCRIPT_DIR="${0:A:h}"
source "$SCRIPT_DIR/installer.zsh"

usage() {
  echo "Usage: ./bootstrap.sh [--upgrade]"
  echo "  --upgrade  Upgrade Brewfile packages, powerlevel10k and configured mise runtimes"
}
if (( $# > 1 )); then usage >&2; exit 2; fi
case "${1-}" in
  '') bundle_mode=--no-upgrade ;;
  --upgrade) bundle_mode=--upgrade ;;
  -h|--help) usage; exit 0 ;;
  *) usage >&2; exit 2 ;;
esac

echo "=== Mac Bootstrap Start ==="

# 1. Xcode CLI tools
if ! xcode-select -p &>/dev/null; then
  echo "Install Xcode Command Line Tools..."
  xcode-select --install
  echo "Wait for install to finish, then re-run script."
  exit 1
fi

# 2. Homebrew (Apple Silicon only)
if [[ ! -x /opt/homebrew/bin/brew ]]; then
  echo "Homebrew not found. Installing..."
  run_installer /bin/bash https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh
else
  echo "Homebrew already installed."
fi

# Load brew env
if [[ -x /opt/homebrew/bin/brew ]]; then
  brew_env="$(/opt/homebrew/bin/brew shellenv zsh)"
  eval "$brew_env"
else
  echo "ERROR: Homebrew installation failed: /opt/homebrew/bin/brew not found"
  exit 1
fi
echo "Using Homebrew: $(brew --prefix) ($(brew --version | head -1))"

echo "=== Brew bundle ==="
brew bundle install "$bundle_mode" --verbose --file "$SCRIPT_DIR/Brewfile"

# 两种模式都检出主仓库记录的版本，不跟踪远端最新提交。
git -C "$SCRIPT_DIR" submodule update --init --recursive -- vendor/zsh-bench

# 3. 仅更新脚本管理的官方仓库，保留用户修改和自定义安装。
p10k_dir="$HOME/powerlevel10k"
p10k_url=https://github.com/romkatv/powerlevel10k.git
if [[ ! -e "$p10k_dir" && ! -L "$p10k_dir" ]]; then
  git clone --depth=1 "$p10k_url" "$p10k_dir"
elif [[ "$bundle_mode" == --upgrade ]]; then
  if [[ ! -d "$p10k_dir/.git" || -L "$p10k_dir" ||
        "$(git -C "$p10k_dir" remote get-url origin)" != "$p10k_url" ||
        "$(git -C "$p10k_dir" branch --show-current)" != master ]]; then
    echo "ERROR: custom powerlevel10k checkout, refusing to update $p10k_dir" >&2
    exit 1
  fi
  changes=$(git -C "$p10k_dir" status --porcelain)
  if [[ -n "$changes" ]]; then
    echo "ERROR: local changes in $p10k_dir, refusing to update" >&2
    exit 1
  fi
  git -C "$p10k_dir" pull --ff-only origin master
fi
if [[ ! -s "$p10k_dir/powerlevel10k.zsh-theme" || ! -s "$p10k_dir/internal/p10k.zsh" ]]; then
  echo "ERROR: incomplete powerlevel10k installation: $p10k_dir" >&2
  exit 1
fi

# 4. Link config files
created=0 repaired=0 unchanged=0 conflicts=0
link_file() {
  local src="$1"
  local dest="$2"
  if [[ ! -e "$src" ]]; then
    echo "ERROR: source not found: $src"
    return 1
  fi
  if [[ -L "$dest" ]]; then
    if [[ ! -e "$dest" ]]; then
      echo "Repair $dest -> $src"
      ln -sfn "$src" "$dest"
      (( ++repaired ))
    elif [[ "$dest" -ef "$src" ]]; then
      (( ++unchanged ))
    else
      echo "WARNING: $dest -> $(readlink "$dest"), expected $src, skipping" >&2
      (( ++conflicts ))
    fi
  elif [[ -e "$dest" ]]; then
    echo "WARNING: $dest exists, skip (please backup manually)" >&2
    (( ++conflicts ))
  else
    echo "Link $src -> $dest"
    mkdir -p "${dest:h}"
    ln -s "$src" "$dest"
    (( ++created ))
  fi
}

source "$SCRIPT_DIR/links.zsh"
echo "Links: $created created, $repaired repaired, $unchanged unchanged, $conflicts conflicts"

# 5. mise install global tools
echo "=== mise install global tools ==="
if [[ ! "$HOME/.config/mise/config.toml" -ef "$SCRIPT_DIR/config/mise.toml" ]]; then
  echo "ERROR: resolve the global mise config conflict before installing runtimes" >&2
  exit 1
fi
mise --cd "$HOME" install
if [[ "$bundle_mode" == --upgrade ]]; then
  tools=$(yq -p toml -oy '.tools | keys | .[]' "$SCRIPT_DIR/config/mise.toml")
  [[ -n "$tools" ]] || { echo "ERROR: no mise tools configured" >&2; exit 1; }
  mise --cd "$HOME" upgrade --no-prune "${(@f)tools}"
fi

echo "=== Done! Restart your terminal ==="
