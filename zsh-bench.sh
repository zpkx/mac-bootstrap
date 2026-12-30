#!/usr/bin/env zsh
set -euo pipefail

SCRIPT_DIR="${0:A:h}"
cd "$SCRIPT_DIR"
BENCH="$SCRIPT_DIR/vendor/zsh-bench/zsh-bench"
history_dir=benchmarks/zsh
export MAC_BOOTSTRAP_ZSH_BENCH=1

# 与上游默认参数一致，数字首参兼容旧入口。
if [[ ${1-} == <-> ]]; then
  set -- --iters "$@"
fi
if [[ ${1-} == --help || ${1-} == -h ]]; then
  echo "  --history  查看所有机器的历史 (ms)"
  echo "  --compare  按场景、轮数和工具版本比较各机器最近两次测试 (ms)"
fi
args=("$@")
typeset -a history_mode compare_mode raw standalone scratch
iters=(--iters 16)
login_mode=(--login yes)
scenario=(--git yes)
zparseopts -D -K -- -history=history_mode -compare=compare_mode \
  {i,-iters}:=iters {l,-login}:=login_mode {g,-git}:=scenario \
  {r,-raw}=raw {s,-standalone}=standalone {d,-scratch-dir}:=scratch || exit 2

if (( $#history_mode || $#compare_mode )); then
  files=("$history_dir"/*/*.json(N))
  if (( ! $#files )); then
    echo "暂无基准记录"
    exit 0
  fi
  jq -rs --argjson compare "$#compare_mode" --arg git "$scenario[2]" \
    --arg login "$login_mode[2]" --arg n "$iters[2]" '
    sort_by(.time) |
    if $compare == 1 then
      map(select(.git == $git and .login == $login and .iters == ($n|tonumber))) |
      if length == 0 then error("没有匹配此场景的记录") else . end |
      .[-1].bench as $version | map(select(.bench == $version)) |
      group_by(.machine) | map(.[-2:][])
    else reverse end |
    (["UTC","Machine","CPU","Git","Login","N","Commit","Bench","Prompt","First","Cmd","Input","Exit"],
     (.[] | [.time,.machine,.cpu,.git,.login,.iters,
       (.commit[:7] + (if .dirty then "*" else "" end)),.bench[:7],
       .metrics.first_prompt_lag_ms,.metrics.first_command_lag_ms,
       .metrics.command_lag_ms,.metrics.input_lag_ms,.metrics.exit_time_ms])) | @tsv
  ' "$files[@]" | column -t -s $'\t'
  exit 0
fi

if [[ ! -x "$BENCH" ]]; then
  echo "请先运行 git -C \"$SCRIPT_DIR\" submodule update --init --recursive -- vendor/zsh-bench" >&2
  exit 1
fi
# 自定义配置和隔离测试不归入当前机器的日常基线。
if (( $# || $#standalone )); then exec "$BENCH" "${args[@]}"; fi
model=$(sysctl -n hw.model)
machine=$(git config --local --get bench.machine || true)
if [[ -z "$machine" ]]; then
  machine=$(scutil --get LocalHostName 2>/dev/null || true)
fi
if [[ -z "$machine" ]]; then
  machine=$(hostname -s 2>/dev/null || true)
fi
machine=${machine:-$model}
if [[ ! "$machine" =~ '^[a-zA-Z0-9][a-zA-Z0-9._,-]{0,63}$' ]]; then
  echo "机器名不适合作为目录名，请用 git config --local bench.machine 设置简短标签" >&2
  exit 2
fi
commit=$(git rev-parse HEAD)
bench_rev=$(git -C vendor/zsh-bench rev-parse HEAD)
changes=$(git status --porcelain -- . ':(exclude)benchmarks/zsh')
timestamp=$(date -u +%Y-%m-%dT%H:%M:%SZ)
echo "正在测试 $machine (git=$scenario[2], login=$login_mode[2], n=$iters[2])" >&2
output=$("$BENCH" "${args[@]}") || { print -ru2 -- "$output"; exit 1; }
print -r -- "$output"

# 只接受上游十个数值字段。--raw 保留终端输出，入库仍取各指标最小值。
record=$(jq -Rsce --arg time "$timestamp" --arg machine "$machine" --arg model "$model" \
  --arg cpu "$(sysctl -n machdep.cpu.brand_string)" --arg os "$(sw_vers -productVersion)" \
  --arg zsh "$ZSH_VERSION" --arg commit "$commit" --arg bench "$bench_rev" \
  --argjson dirty "${#changes}" --arg git "$scenario[2]" --arg login "$login_mode[2]" \
  --arg n "$iters[2]" '
  [split("\n")[] |
    capture("^(?<key>creates_tty|has_(compsys|syntax_highlighting|autosuggestions|git_prompt)|(first_prompt|first_command|command|input)_lag_ms|exit_time_ms)=(?<value>.*)$") |
    .value |= ([scan("[0-9.]+") | tonumber] | min)] | from_entries |
  if length != 10 or any(.[]; . == null) then error("基准输出不完整") else
    {time:$time,machine:$machine,model:$model,cpu:$cpu,macos:$os,zsh:$zsh,
     commit:$commit,dirty:($dirty>0),bench:$bench,git:$git,login:$login,iters:($n|tonumber),metrics:.}
  end' <<< "$output")
dir="$history_dir/$machine"
mkdir -p "$dir"
file="$dir/${timestamp//:/-}.json"
setopt noclobber
print -r -- "$record" | jq . > "$file"
echo "已保存 $file" >&2
