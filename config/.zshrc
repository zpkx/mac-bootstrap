# homebrew
eval "$(/opt/homebrew/bin/brew shellenv)"

# mise
eval "$(mise activate zsh)"

# uv completion
eval "$(uv generate-shell-completion zsh)"

# 你自己可以再加：alias、PATH 等
