#!/usr/bin/env zsh
set -euo pipefail

# 仅支持 Apple Silicon
if [[ "$(uname -m)" != "arm64" ]]; then
  echo "ERROR: agents.sh only supports Apple Silicon (arm64)"
  exit 1
fi

UPGRADE=0
for arg in "$@"; do
  case "$arg" in
    --upgrade)
      UPGRADE=1
      ;;
    -h|--help)
      echo "Usage: ./agents.sh [--upgrade]"
      exit 0
      ;;
    *)
      echo "ERROR: unknown argument: $arg"
      exit 1
      ;;
  esac
done

# 原生安装器产物位于 ~/.local/bin；Apple Silicon Homebrew 默认位于 /opt/homebrew/bin
export PATH="/opt/homebrew/bin:$HOME/.local/bin:$PATH"

# 检查 Homebrew（Orca cask 需要）
if ! command -v brew &>/dev/null; then
  echo "ERROR: Homebrew not found: brew"
  exit 1
fi

echo "=== Agents Install Start ==="

install_claude() {
  if (( ! UPGRADE )) && command -v claude &>/dev/null; then
    echo "Claude Code already installed: $(command -v claude)"
    return 0
  fi
  echo "=== Install Claude Code ==="
  curl -fsSL https://claude.ai/install.sh | bash
}

install_codex() {
  if (( ! UPGRADE )) && command -v codex &>/dev/null; then
    echo "Codex already installed: $(command -v codex)"
    return 0
  fi
  echo "=== Install Codex ==="
  curl -fsSL https://chatgpt.com/codex/install.sh | sh
}

install_traecli() {
  if (( ! UPGRADE )) && command -v traecli &>/dev/null; then
    echo "TRAE CLI already installed: $(command -v traecli)"
    return 0
  fi
  echo "=== Install TRAE CLI ==="
  sh -c "$(curl -fsSL https://trae.cn/trae-cli/install_v2.sh)"
}

install_orca() {
  local app
  for app in "/Applications/Orca.app" "/Applications/Orca Desktop.app"; do
    if (( ! UPGRADE )) && [[ -d "$app" ]]; then
      echo "Orca already installed: $app"
      return 0
    fi
  done
  echo "=== Install Orca ==="
  if (( UPGRADE )); then
    brew upgrade --cask stablyai/orca/orca || brew install --cask stablyai/orca/orca
  else
    brew install --cask stablyai/orca/orca
  fi
}

install_claude
install_codex
install_traecli
install_orca

echo "=== 📋 Summary ==="
if command -v claude &>/dev/null; then
  echo "🤖 claude: $(claude --version 2>/dev/null | head -1)"
else
  echo "❌ claude: not found"
fi
if command -v codex &>/dev/null; then
  echo "🧠 codex: $(codex --version 2>/dev/null | head -1)"
else
  echo "❌ codex: not found"
fi
if command -v traecli &>/dev/null; then
  echo "🛠️ traecli: $(traecli --version 2>/dev/null | head -1)"
else
  echo "❌ traecli: not found"
fi
if command -v orca &>/dev/null; then
  echo "🐋 orca: $(command -v orca)"
else
  echo "❌ orca: not found"
fi

echo "🎉 === Done! Restart your terminal ==="
