# cache dir for generated shell init scripts
ZSH_CACHE_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/zsh"
[[ -d "$ZSH_CACHE_DIR" ]] || mkdir -p "$ZSH_CACHE_DIR"

# homebrew (cached: regenerate only when brew binary is newer)
BREW_CACHE="$ZSH_CACHE_DIR/brew-shellenv.zsh"
if [[ ! -s "$BREW_CACHE" || /opt/homebrew/bin/brew -nt "$BREW_CACHE" ]]; then
  /opt/homebrew/bin/brew shellenv zsh >| "$BREW_CACHE"
fi
source "$BREW_CACHE"

# mise
eval "$(mise activate zsh)"

# completion init (required before any completion script)
autoload -Uz compinit
if [[ -n ~/.zcompdump(#qN.mh+24.) ]]; then
  compinit
else
  compinit -C
fi

# case-insensitive completion matching
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Z} m:{A-Z}={a-z}'

# uv completion (cached: regenerate only when uv binary is newer)
if (( ${+commands[uv]} )); then
  UV_CACHE="$ZSH_CACHE_DIR/uv-completion.zsh"
  if [[ ! -s "$UV_CACHE" || "$commands[uv]" -nt "$UV_CACHE" ]]; then
    uv generate-shell-completion zsh >| "$UV_CACHE"
  fi
  source "$UV_CACHE"
fi

# 你自己可以再加：alias、PATH 等
