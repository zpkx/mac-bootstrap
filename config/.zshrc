# ============================================================
# .zshrc — mac-bootstrap 基线
# 顺序：instant prompt → brew → mise → compinit → git → suggestions → prompt → highlight
# ============================================================

# Enable Powerlevel10k instant prompt. Should stay close to the top of ~/.zshrc.
if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

# ------------------------------------------------------------
# 0. 基本选项
# ------------------------------------------------------------
setopt autocd extendedglob nocompletealiases
unsetopt beep

# ------------------------------------------------------------
# 1. 历史
# ------------------------------------------------------------
HISTFILE="$HOME/.zsh_history"
HISTSIZE=20000
SAVEHIST=20000
setopt appendhistory sharehistory histignorealldups histverify

# ------------------------------------------------------------
# 2. cache dir for generated shell init scripts
# ------------------------------------------------------------
ZSH_CACHE_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/zsh"
[[ -d "$ZSH_CACHE_DIR" ]] || mkdir -p "$ZSH_CACHE_DIR"

# 在同一目录生成并校验，成功后原子替换。失败时保留上次可用的缓存。
_refresh_zsh_cache() {
  local cache_file="$1" tmp
  shift
  [[ -s "$cache_file" && ! "$1" -nt "$cache_file" ]] && return 0
  tmp=$(mktemp "$cache_file.XXXXXXXX") || return 1
  {
    if "$@" >| "$tmp" && [[ -s "$tmp" ]] && /bin/zsh -fn "$tmp"; then
      mv -f "$tmp" "$cache_file" || return 1
    else
      print -u2 "Cannot refresh $cache_file"
      return 1
    fi
  } always {
    [[ ! -e "$tmp" ]] || unlink "$tmp"
  }
}

# ------------------------------------------------------------
# 3. homebrew (cached: regenerate only when brew binary is newer)
# ------------------------------------------------------------
BREW_CACHE="$ZSH_CACHE_DIR/brew-shellenv.zsh"
# 已加载 brew 的父 shell 可能使 shellenv 输出为空，仅为生成器指定基础 PATH。
PATH=/usr/bin:/bin:/usr/sbin:/sbin _refresh_zsh_cache "$BREW_CACHE" /opt/homebrew/bin/brew shellenv zsh
[[ ! -s "$BREW_CACHE" ]] || source "$BREW_CACHE"

# ------------------------------------------------------------
# 4. mise
# ------------------------------------------------------------
if (( ${+commands[mise]} )); then
  eval "$(mise activate zsh)"
fi

# ------------------------------------------------------------
# 5. completion init (required before any completion script)
# ------------------------------------------------------------
typeset -U FPATH fpath
fpath+=("$HOMEBREW_PREFIX/share/zsh/site-functions")
autoload -Uz compinit
if [[ -n ~/.zcompdump(#qN.mh+24.) ]]; then
  compinit
else
  compinit -C
fi

# case-insensitive completion matching
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Z} m:{A-Z}={a-z}'
zstyle ':completion:*' menu select
zstyle ':completion:*' list-colors ''

# ------------------------------------------------------------
# 6. uv completion (autoload)
# ------------------------------------------------------------
if (( ${+commands[uv]} )); then
  # uv 生成的脚本支持 zsh autoload，首次补全时才解析函数体。
  UV_COMPLETION="$HOMEBREW_PREFIX/share/zsh/site-functions/_uv"
  if [[ ! -s "$UV_COMPLETION" ]]; then
    UV_COMPLETION="$ZSH_CACHE_DIR/_uv"
    _refresh_zsh_cache "$UV_COMPLETION" "$commands[uv]" generate-shell-completion zsh
  fi
  if [[ -s "$UV_COMPLETION" ]]; then
    autoload -Uz "$UV_COMPLETION"
    compdef _uv uv
  fi
fi

# ------------------------------------------------------------
# 7. git：高频短别名 + forgit 交互式
# ------------------------------------------------------------
alias g='git'
alias gaa='git add -A'
alias gc='git commit'
alias gcm='git commit -m'
alias gst='git status'
alias gl='git pull'
alias gp='git push'
gsup() {
  local remote branch
  remote="$(git remote 2>/dev/null | head -n1)"
  branch="$(git symbolic-ref --quiet --short HEAD 2>/dev/null)"
  if [[ -z "$remote" || -z "$branch" ]]; then
    echo "gsup: no git remote or not on a branch" >&2
    return 1
  fi
  git push --set-upstream "$remote" "$branch" "$@"
}

export FZF_DEFAULT_OPTS=" \
--color=bg+:#313244,bg:#1e1e2e,spinner:#f5e0dc,hl:#f38ba8 \
--color=fg:#cdd6f4,header:#f38ba8,info:#cba6f7,pointer:#f5e0dc \
--color=marker:#b4befe,fg+:#cdd6f4,prompt:#cba6f7,hl+:#f38ba8 \
--color=selected-bg:#45475a \
--color=border:#6c7086,label:#cdd6f4"

export FORGIT_FZF_DEFAULT_OPTS="--height 60% --layout=reverse --border"
# 如果不想 forgit 抢占 ga/gd/glo 等名字，取消下面这行注释
# export FORGIT_NO_ALIASES=1

if [[ -f "$HOMEBREW_PREFIX/share/forgit/forgit.plugin.zsh" ]]; then
  source "$HOMEBREW_PREFIX/share/forgit/forgit.plugin.zsh"
fi

# ------------------------------------------------------------
# 8. 自动建议（放 prompt 之前）
# ------------------------------------------------------------
if [[ -f "$HOMEBREW_PREFIX/share/zsh-autosuggestions/zsh-autosuggestions.zsh" ]]; then
  ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE="fg=8"
  ZSH_AUTOSUGGEST_STRATEGY=(history)
  ZSH_AUTOSUGGEST_BUFFER_MAX_SIZE=200
  source "$HOMEBREW_PREFIX/share/zsh-autosuggestions/zsh-autosuggestions.zsh"
fi

# ------------------------------------------------------------
# 9. history-based 快捷键（和 autosuggestions 互补）
# ------------------------------------------------------------
autoload -Uz up-line-or-beginning-search down-line-or-beginning-search
zle -N up-line-or-beginning-search
zle -N down-line-or-beginning-search
bindkey '^[[A' up-line-or-beginning-search
bindkey '^[[B' down-line-or-beginning-search

# ------------------------------------------------------------
# 10. powerlevel10k
# ------------------------------------------------------------
if [[ -r ~/powerlevel10k/powerlevel10k.zsh-theme ]]; then
  source ~/powerlevel10k/powerlevel10k.zsh-theme
  [[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh
fi

# ------------------------------------------------------------
# 11. zoxide 目录快速跳转（z / zi）
# ------------------------------------------------------------
if (( ${+commands[zoxide]} )); then
  # 自定义 _ZO_* 环境变量会改变生成结果。
  if [[ -n ${(k)parameters[(I)_ZO_*]} ]]; then
    eval "$(zoxide init zsh)"
  else
    ZOXIDE_CACHE="$ZSH_CACHE_DIR/zoxide-init.zsh"
    _refresh_zsh_cache "$ZOXIDE_CACHE" "$commands[zoxide]" init zsh
    [[ ! -s "$ZOXIDE_CACHE" ]] || source "$ZOXIDE_CACHE"
  fi
fi
unfunction _refresh_zsh_cache

# ------------------------------------------------------------
# 12. 语法高亮 —— 必须最后，之后不要再 source 其他 zle 插件
# ------------------------------------------------------------
# Catppuccin Mocha 配色，须放在 source 插件之前
ZSH_HIGHLIGHT_HIGHLIGHTERS=(main cursor)
typeset -gA ZSH_HIGHLIGHT_STYLES
ZSH_HIGHLIGHT_STYLES[comment]='fg=#585b70'
ZSH_HIGHLIGHT_STYLES[alias]='fg=#a6e3a1'
ZSH_HIGHLIGHT_STYLES[suffix-alias]='fg=#a6e3a1'
ZSH_HIGHLIGHT_STYLES[global-alias]='fg=#a6e3a1'
ZSH_HIGHLIGHT_STYLES[function]='fg=#a6e3a1'
ZSH_HIGHLIGHT_STYLES[command]='fg=#a6e3a1'
ZSH_HIGHLIGHT_STYLES[precommand]='fg=#a6e3a1,italic'
ZSH_HIGHLIGHT_STYLES[autodirectory]='fg=#fab387,italic'
ZSH_HIGHLIGHT_STYLES[single-hyphen-option]='fg=#fab387'
ZSH_HIGHLIGHT_STYLES[double-hyphen-option]='fg=#fab387'
ZSH_HIGHLIGHT_STYLES[back-quoted-argument]='fg=#cba6f7'
ZSH_HIGHLIGHT_STYLES[builtin]='fg=#a6e3a1'
ZSH_HIGHLIGHT_STYLES[reserved-word]='fg=#a6e3a1'
ZSH_HIGHLIGHT_STYLES[hashed-command]='fg=#a6e3a1'
ZSH_HIGHLIGHT_STYLES[commandseparator]='fg=#f38ba8'
ZSH_HIGHLIGHT_STYLES[command-substitution-delimiter]='fg=#cdd6f4'
ZSH_HIGHLIGHT_STYLES[command-substitution-delimiter-unquoted]='fg=#cdd6f4'
ZSH_HIGHLIGHT_STYLES[process-substitution-delimiter]='fg=#cdd6f4'
ZSH_HIGHLIGHT_STYLES[back-quoted-argument-delimiter]='fg=#f38ba8'
ZSH_HIGHLIGHT_STYLES[back-double-quoted-argument]='fg=#f38ba8'
ZSH_HIGHLIGHT_STYLES[back-dollar-quoted-argument]='fg=#f38ba8'
ZSH_HIGHLIGHT_STYLES[command-substitution-quoted]='fg=#f9e2af'
ZSH_HIGHLIGHT_STYLES[command-substitution-delimiter-quoted]='fg=#f9e2af'
ZSH_HIGHLIGHT_STYLES[single-quoted-argument]='fg=#f9e2af'
ZSH_HIGHLIGHT_STYLES[single-quoted-argument-unclosed]='fg=#eba0ac'
ZSH_HIGHLIGHT_STYLES[double-quoted-argument]='fg=#f9e2af'
ZSH_HIGHLIGHT_STYLES[double-quoted-argument-unclosed]='fg=#eba0ac'
ZSH_HIGHLIGHT_STYLES[rc-quote]='fg=#f9e2af'
ZSH_HIGHLIGHT_STYLES[dollar-quoted-argument]='fg=#cdd6f4'
ZSH_HIGHLIGHT_STYLES[dollar-quoted-argument-unclosed]='fg=#eba0ac'
ZSH_HIGHLIGHT_STYLES[dollar-double-quoted-argument]='fg=#cdd6f4'
ZSH_HIGHLIGHT_STYLES[assign]='fg=#cdd6f4'
ZSH_HIGHLIGHT_STYLES[named-fd]='fg=#cdd6f4'
ZSH_HIGHLIGHT_STYLES[numeric-fd]='fg=#cdd6f4'
ZSH_HIGHLIGHT_STYLES[unknown-token]='fg=#eba0ac'
ZSH_HIGHLIGHT_STYLES[path]='fg=#cdd6f4,underline'
ZSH_HIGHLIGHT_STYLES[path_pathseparator]='fg=#f38ba8,underline'
ZSH_HIGHLIGHT_STYLES[path_prefix]='fg=#cdd6f4,underline'
ZSH_HIGHLIGHT_STYLES[path_prefix_pathseparator]='fg=#f38ba8,underline'
ZSH_HIGHLIGHT_STYLES[globbing]='fg=#cdd6f4'
ZSH_HIGHLIGHT_STYLES[history-expansion]='fg=#cba6f7'
ZSH_HIGHLIGHT_STYLES[back-quoted-argument-unclosed]='fg=#eba0ac'
ZSH_HIGHLIGHT_STYLES[redirection]='fg=#cdd6f4'
ZSH_HIGHLIGHT_STYLES[arg0]='fg=#cdd6f4'
ZSH_HIGHLIGHT_STYLES[default]='fg=#cdd6f4'
ZSH_HIGHLIGHT_STYLES[cursor]='fg=#cdd6f4'
if [[ -f "$HOMEBREW_PREFIX/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh" ]]; then
  source "$HOMEBREW_PREFIX/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh"
fi

# ------------------------------------------------------------
# 13. 你的自定义（alias / PATH / 函数）放这里之后
# ------------------------------------------------------------
# 只在基准测试子进程中禁用历史文件，避免模拟命令进入共享历史。
if [[ ${MAC_BOOTSTRAP_ZSH_BENCH:-} == 1 ]]; then
  unset HISTFILE
fi

# 用户级可执行文件（claude / codex / orca 等原生安装器产物）
typeset -U PATH path
export PATH="$HOME/.local/bin:$PATH"

export EZA_CONFIG_DIR="$HOME/.config/eza"
alias ls='eza'
alias ll='eza -al'
alias la='eza -a'

alias gcl='git clone'

export BAT_THEME="Catppuccin Mocha"

# 给指定目录（默认当前目录）下所有 node_modules 打上 Spotlight 忽略标记
ignore_node_modules() {
  local root="${1:-.}"
  local dir
  find "$root" -type d -name node_modules -prune -print | while IFS= read -r dir; do
    touch "$dir/.metadata_never_index"
  done
}
