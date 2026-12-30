# bootstrap.sh 和 doctor.sh 各自定义 link_file，共用以下映射。
link_file "$SCRIPT_DIR/config/.zshrc" ~/.zshrc
link_file "$SCRIPT_DIR/config/.p10k.zsh" ~/.p10k.zsh
link_file "$SCRIPT_DIR/config/.gitconfig" ~/.gitconfig
link_file "$SCRIPT_DIR/config/eza/theme.yml" ~/.config/eza/theme.yml
link_file "$SCRIPT_DIR/config/zed/settings.json" ~/.config/zed/settings.json
link_file "$SCRIPT_DIR/config/zed/themes/catppuccin.json" ~/.config/zed/themes/catppuccin.json
link_file "$SCRIPT_DIR/config/mise.toml" ~/.config/mise/config.toml
