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

# Git config
link_file "$SCRIPT_DIR/config/.gitconfig" ~/.gitconfig

# eza theme
mkdir -p ~/.config/eza
link_file "$SCRIPT_DIR/config/eza/theme.yml" ~/.config/eza/theme.yml

# Zed config
mkdir -p ~/.config/zed/themes
link_file "$SCRIPT_DIR/config/zed/settings.json" ~/.config/zed/settings.json
link_file "$SCRIPT_DIR/config/zed/themes/catppuccin.json" ~/.config/zed/themes/catppuccin.json

# 5. mise install global tools
echo "=== mise install global tools ==="
mkdir -p ~/.config/mise
link_file "$SCRIPT_DIR/config/mise.toml" ~/.config/mise/config.toml
mise install

echo "=== Done! Restart your terminal ==="
