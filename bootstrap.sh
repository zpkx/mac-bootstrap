#!/usr/bin/env zsh
set -euo pipefail

SCRIPT_DIR="${0:A:h}"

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
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
else
  echo "Homebrew already installed."
fi

# Load brew env
if [[ -x /opt/homebrew/bin/brew ]]; then
  eval "$(/opt/homebrew/bin/brew shellenv zsh)"
else
  echo "ERROR: Homebrew installation failed: /opt/homebrew/bin/brew not found"
  exit 1
fi
echo "Using Homebrew: $(brew --prefix) ($(brew --version | head -1))"

echo "=== Brew bundle ==="
brew bundle --verbose --file "$SCRIPT_DIR/Brewfile"

# 3. Install powerlevel10k
if [[ ! -d ~/powerlevel10k ]]; then
  echo "=== Install powerlevel10k ==="
  git clone --depth=1 https://github.com/romkatv/powerlevel10k.git ~/powerlevel10k
else
  echo "powerlevel10k already installed: ~/powerlevel10k"
fi

# 4. Link config files
link_file() {
  local src="$1"
  local dest="$2"
  if [[ ! -e "$src" ]]; then
    echo "ERROR: source not found: $src"
    return 1
  fi
  if [[ -L "$dest" ]]; then
    echo "Symlink exists: $dest"
  elif [[ -e "$dest" ]]; then
    echo "WARNING: $dest exists, skip (please backup manually)"
  else
    echo "Link $src -> $dest"
    ln -s "$src" "$dest"
  fi
}

link_file "$SCRIPT_DIR/config/.zshrc" ~/.zshrc

# Ghostty config
# mkdir -p ~/.config/ghostty
# link_file "$SCRIPT_DIR/config/ghostty/config" ~/.config/ghostty/config

# Rex config
mkdir -p ~/.config/rex
link_file "$SCRIPT_DIR/config/rex/init.lua" ~/.config/rex/init.lua
if command -v rex &>/dev/null; then
  rex config check
  rex config reload || true
fi

# p10k config
link_file "$SCRIPT_DIR/config/.p10k.zsh" ~/.p10k.zsh

# 5. Setup global git config
setup_git() {
  echo "=== Setup global git config ==="
  local current_name current_email input_name="" input_email=""
  current_name="$(git config --global user.name || true)"
  current_email="$(git config --global user.email || true)"

  if [[ -t 0 ]]; then
    read -r "input_name?Git user.name [${current_name:-Peng Zhang}]: "
    read -r "input_email?Git user.email [${current_email:-zpkx@qq.com}]: "
  fi

  git config --global user.name "${input_name:-${current_name:-Peng Zhang}}"
  git config --global user.email "${input_email:-${current_email:-zpkx@qq.com}}"

  # 可选开发友好 git 全局配置，按需注释
#   git config --global core.editor "cursor"
#   git config --global pull.rebase true
#   git config --global init.defaultBranch "main"
#   git config --global core.autocrlf input
}

setup_git


# 6. mise install global tools
echo "=== mise install global tools ==="
mkdir -p ~/.config/mise
link_file "$SCRIPT_DIR/config/mise.toml" ~/.config/mise/config.toml
mise install

echo "=== Done! Restart your terminal ==="
