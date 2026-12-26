#!/usr/bin/env zsh
set -euo pipefail

echo "=== Mac Bootstrap Start ==="

# 1. Xcode CLI tools
if ! xcode-select -p &>/dev/null; then
  echo "Install Xcode Command Line Tools..."
  xcode-select --install
  echo "Wait for install to finish, then re-run script."
  exit 1
fi

# 2. Homebrew
if ! command -v brew &>/dev/null; then
  echo "Install Homebrew..."
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
fi

# brew env for Apple Silicon
eval "$(/opt/homebrew/bin/brew shellenv)"

echo "=== Brew bundle ==="
brew bundle --file ./Brewfile

# 3. Link config files
link_file() {
  local src="$1"
  local dest="$2"
  if [[ -L "$dest" ]]; then
    echo "Symlink exists: $dest"
  elif [[ -f "$dest" ]]; then
    echo "WARNING: $dest exists, skip (please backup manually)"
  else
    echo "Link $src -> $dest"
    ln -s "$src" "$dest"
  fi
}

mkdir -p ~/.config/ghostty
link_file "$PWD/config/ghostty/config" ~/.config/ghostty/config
link_file "$PWD/config/.zshrc" ~/.zshrc

# 4. Setup global git config
setup_git() {
  echo "=== Setup global git config ==="
  local current_name current_email input_name input_email
  current_name="$(git config --global user.name || true)"
  current_email="$(git config --global user.email || true)"

  read -r "input_name?Git user.name [${current_name:-Peng Zhang}]: "
  read -r "input_email?Git user.email [${current_email:-zpkx@qq.com}]: "

  git config --global user.name "${input_name:-${current_name:-Peng Zhang}}"
  git config --global user.email "${input_email:-${current_email:-zpkx@qq.com}}"

  # 可选开发友好 git 全局配置，按需注释
#   git config --global core.editor "cursor"
#   git config --global pull.rebase true
#   git config --global init.defaultBranch "main"
#   git config --global core.autocrlf input
}

setup_git


# 5. mise install global tools
echo "=== mise install global tools ==="
mise install
mise use -g -f ./mise.toml

# 5. uv setup
echo "=== uv setup ==="
uv python install 3.13 || true

echo "=== Done! Restart your terminal ==="
