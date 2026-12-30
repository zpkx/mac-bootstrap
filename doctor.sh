#!/usr/bin/env zsh
set -euo pipefail

SCRIPT_DIR="${0:A:h}"
cd "$SCRIPT_DIR"
export PATH="/opt/homebrew/bin:$PATH"
export MISE_OFFLINE=1 MISE_AUTO_INSTALL=0
failures=0 warnings=0

ok()   { print -r -- "[OK]   $*" }
warn() { (( ++warnings )); print -r -- "[WARN] $*" }
fail() { (( ++failures )); print -r -- "[FAIL] $*" }

print '环境'
[[ "$(uname -m)" == arm64 ]] && ok 'Apple Silicon' || fail '需要 arm64 环境'
xcode-select -p &>/dev/null && ok 'Xcode CLI tools' || fail '请安装 Xcode CLI tools'
[[ -x /opt/homebrew/bin/brew ]] && ok Homebrew || fail '缺少 /opt/homebrew/bin/brew'

# 只读取本机记录，避免 brew 查询远端元数据。opt 也支持 delta 等别名。
check_packages() {
  local line kind name target
  local pattern='^[[:space:]]*(brew|tap|cask)[[:space:]]+"([^"]+)"[[:space:]]*(#.*)?$'
  local count=0
  while IFS= read -r line || [[ -n "$line" ]]; do
    [[ "$line" =~ '^[[:space:]]*(#|$)' ]] && continue
    if [[ ! "$line" =~ $pattern ]]; then
      warn "未识别 Brewfile 声明 $line"
      continue
    fi
    kind=$match[1]
    name=$match[2]
    case "$kind" in
      brew) target="/opt/homebrew/opt/${name:t}" ;;
      tap)  target="/opt/homebrew/Library/Taps/${name:h}/homebrew-${name:t}" ;;
      cask) target="/opt/homebrew/Caskroom/${name:t}/.metadata" ;;
    esac
    if [[ -d "$target" ]]; then
      (( ++count ))
    else
      fail "未找到 $kind $name ($target)"
    fi
  done < "$SCRIPT_DIR/Brewfile"
  print "       Brewfile 已找到 $count 项（含 tap）"
}
if [[ -s Brewfile ]]; then check_packages; else fail 'Brewfile 缺失或为空'; fi

print '\n配置软链'
link_file() {
  local src="$1" dest="$2"
  if [[ ! -s "$src" ]]; then
    fail "源文件缺失或为空 $src"
  elif [[ -L "$dest" && ! -e "$dest" ]]; then
    fail "失效 $dest -> $(readlink "$dest")"
  elif [[ ! -e "$dest" ]]; then
    fail "缺失 $dest"
  elif [[ ! -L "$dest" ]]; then
    fail "已有普通文件或目录 $dest，请手动确认"
  elif [[ ! "$dest" -ef "$src" ]]; then
    fail "$dest -> $(readlink "$dest")，预期 $src"
  else
    ok "$dest"
  fi
}
source "$SCRIPT_DIR/links.zsh"

print '\n运行时'
check_runtimes() {
  local specs tool expected binary version
  if ! specs=$(yq -p toml -oy '.tools | to_entries | .[] | .key + " " + .value' config/mise.toml) || [[ -z "$specs" ]]; then
    fail '无法读取 config/mise.toml'
    return
  fi
  while read -r tool expected; do
    if ! binary=$(mise which "$tool" 2>/dev/null) || [[ ! -x "$binary" ]]; then
      fail "mise 未找到 $tool $expected"
    elif ! version=$("$binary" --version 2>&1); then
      fail "$tool --version 执行失败"
    else
      version=${version#Python }
      version=${version#v}
      if [[ "$version" == "$expected" || "$version" == "$expected".* ]]; then
        ok "$tool $version"
      else
        fail "$tool $version，预期 $expected"
      fi
    fi
  done <<< "$specs"
}
# mise which 会记录已读取的配置，将状态和缓存隔离在临时目录。
scratch=$(mktemp -d)
{
  export MISE_STATE_DIR="$scratch/state" MISE_CACHE_DIR="$scratch/cache"
  check_runtimes
} always {
  find "$scratch" -depth -delete
}

print '\nZsh 基准工具'
bench_dir=vendor/zsh-bench
if [[ ! -e "$bench_dir/.git" ]]; then
  fail 'zsh-bench 未初始化，请运行 git submodule update --init --recursive'
elif [[ ! -x "$bench_dir/zsh-bench" ]]; then
  fail 'zsh-bench 入口缺失或不可执行'
elif ! expected_rev=$(git rev-parse ":$bench_dir") || ! actual_rev=$(git -C "$bench_dir" rev-parse HEAD); then
  fail '无法读取 zsh-bench 版本'
elif [[ "$actual_rev" != "$expected_rev" ]]; then
  fail "zsh-bench ${actual_rev[1,7]}，预期 ${expected_rev[1,7]}"
else
  ok "zsh-bench ${actual_rev[1,7]}"
fi

print '\nShell 与主题'
for plugin in ~/powerlevel10k/powerlevel10k.zsh-theme ~/powerlevel10k/internal/p10k.zsh \
  /opt/homebrew/share/forgit/forgit.plugin.zsh \
  /opt/homebrew/share/zsh-autosuggestions/zsh-autosuggestions.zsh \
  /opt/homebrew/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh; do
  [[ -s "$plugin" && -r "$plugin" ]] && ok "${plugin:t}" || fail "插件不可用 $plugin"
done
[[ -s config/rex/themes/catppuccin-mocha.conf ]] && ok 'Rex 主题源文件（手动导入）' || warn 'Rex 主题源文件缺失'
yq -e 'tag == "!!map"' config/eza/theme.yml >/dev/null && ok 'eza 主题 YAML' || warn '检查 eza 主题文件'
if jq -e --slurp '.[0].theme == "Catppuccin Mocha" and any(.[1].themes[]; .name == "Catppuccin Mocha")' \
  config/zed/settings.json config/zed/themes/catppuccin.json >/dev/null; then
  ok 'Zed Catppuccin Mocha'
else
  warn '检查 Zed 主题名及主题文件'
fi
bat --list-themes | grep -Fx 'Catppuccin Mocha' >/dev/null && ok 'bat Catppuccin Mocha' || warn 'bat 未找到 Catppuccin Mocha'
# 排除当前 shell 的 BAT_THEME，确认 Git 单独调用 delta 时也使用 Mocha。
if delta_config=$(env -u BAT_THEME delta --show-config) &&
   grep -Eq '^[[:space:]]*features[[:space:]]*=.*[[:space:]]catppuccin-mocha([[:space:]]|$)' <<< "$delta_config" &&
   grep -Eq '^[[:space:]]*syntax-theme[[:space:]]*= Catppuccin Mocha$' <<< "$delta_config" &&
   git config --global --get delta.catppuccin-mocha.syntax-theme >/dev/null; then
  ok 'delta Catppuccin Mocha'
else
  warn '检查 delta 的 catppuccin-mocha 配置与实际语法主题'
fi

print "\n$failures 项失败，$warnings 项提醒"
(( failures == 0 ))
