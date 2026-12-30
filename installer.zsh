# 由 bootstrap.sh 和 agents.sh 加载。下载完成后才执行，避免运行截断的脚本。
run_installer() {
  local interpreter="$1" url="$2" installer
  installer="$(mktemp)" || return 1
  {
    if ! curl -fsSL --proto '=https' --proto-redir '=https' -o "$installer" "$url"; then
      echo "ERROR: download failed: $url" >&2
      return 1
    fi
    if [[ ! -s "$installer" ]]; then
      echo "ERROR: empty installer: $url" >&2
      return 1
    fi
    "$interpreter" "$installer"
  } always {
    unlink "$installer"
  }
}
