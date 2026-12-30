#!/usr/bin/env zsh
set -euo pipefail

SCRIPT_DIR="${0:A:h}"
BENCH="$SCRIPT_DIR/vendor/zsh-bench/zsh-bench"
if [[ ! -x "$BENCH" ]]; then
  echo "请先运行 git -C \"$SCRIPT_DIR\" submodule update --init --recursive -- vendor/zsh-bench" >&2
  exit 1
fi

# 兼容 ./zsh-bench.sh 20，其余参数交给上游解析。
if [[ ${1-} == <-> ]]; then
  set -- --iters "$@"
fi
export MAC_BOOTSTRAP_ZSH_BENCH=1
exec "$BENCH" "$@"
