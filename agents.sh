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
      echo "Usage: ./agents.sh [--upgrade] (claude, codex, traecli)"
      exit 0
      ;;
    *)
      echo "ERROR: unknown argument: $arg"
      exit 1
      ;;
  esac
done

SCRIPT_DIR="${0:A:h}"
source "$SCRIPT_DIR/installer.zsh"
export PATH="$HOME/.local/bin:/opt/homebrew/bin:$PATH"

install_cli() {
  local cli="$1" interpreter="$2" url="$3" version
  if (( UPGRADE )) || ! command -v "$cli" &>/dev/null; then
    echo "=== Install $cli ==="
    run_installer "$interpreter" "$url"
    rehash
  fi
  if ! command -v "$cli" &>/dev/null; then
    echo "ERROR: $cli not found after installation" >&2
    return 1
  fi
  if ! version="$("$cli" --version)" || [[ -z "$version" ]]; then
    echo "ERROR: cannot verify $cli --version" >&2
    return 1
  fi
  echo "$cli: $version"
}

install_cli claude /bin/bash https://claude.ai/install.sh
install_cli codex /bin/sh https://chatgpt.com/codex/install.sh
install_cli traecli /bin/sh https://trae.cn/trae-cli/install_v2.sh

echo "=== Done! Restart your terminal ==="
