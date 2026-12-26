#!/usr/bin/env zsh
set -euo pipefail

echo "===== macOS 系统偏好设置（开荒） ====="

# 注意：很多设置需要重启对应 App / 注销后才完全生效

# ------------------------------
# 键盘
# ------------------------------
# 按键重复速度、延迟（适合敲命令、vim）
defaults write -g KeyRepeat -int 2
defaults write -g InitialKeyRepeat -int 15

# 按 F 键默认就是功能键，不需要按住 fn
defaults write -g com.apple.keyboard.fnState -bool true

# 禁用自动大写、自动引号、自动句号（开发写代码很干扰）
defaults write -g NSAutomaticCapitalizationEnabled -bool false
defaults write -g NSAutomaticDashSubstitutionEnabled -bool false
defaults write -g NSAutomaticPeriodSubstitutionEnabled -bool false
defaults write -g NSAutomaticQuoteSubstitutionEnabled -bool false

# ------------------------------
# 触控板
# ------------------------------
# 轻点来点按（不用硬按）
defaults write com.apple.trackpad Clicking -bool true

# 三指拖移（拖拽窗口，开发常用）
defaults write com.apple.trackpad threeFingerDrag -bool true

# 查找触控板相关的其他值可以用：defaults read com.apple.trackpad

# ------------------------------
# 截图
# ------------------------------
# 截图保存位置 → ~/Pictures/Screenshots
mkdir -p ~/Pictures/Screenshots
defaults write com.apple.screencapture location -string "${HOME}/Pictures/Screenshots"

# 截图去掉阴影
# defaults write com.apple.screencapture disable-shadow -bool true

# 截图不显示缩略图预览（按需改 true 打开）
# defaults write com.apple.screencapture show-thumbnail -bool false

# ------------------------------
# Finder
# ------------------------------
# 显示隐藏文件
defaults write com.apple.finder AppleShowAllFiles -bool true

# 显示路径栏
defaults write com.apple.finder ShowPathbar -bool true

# 显示状态栏
defaults write com.apple.finder ShowStatusBar -bool true

# 新窗口打开位置：用户目录
defaults write com.apple.finder NewWindowTarget -string "PfHm"
defaults write com.apple.finder NewWindowTargetPath -string "file://${HOME}/"

# 不生成 .DS_Store 在网络/U盘
defaults write com.apple.desktopservices DSDontWriteNetworkStores -bool true
defaults write com.apple.desktopservices DSDontWriteUSBStores -bool true

# 重启 Finder 生效
killall Finder

# ------------------------------
# 其他小项（开发友好）
# ------------------------------
# 滚动方向：自然（true=mac 默认；false=传统鼠标方向）
# defaults write -g com.apple.swipescrolldirection -bool true

# 禁止自动整理桌面
defaults write com.apple.finder DesktopViewOptions -dict-add "IconViewSettings" -dict-add "arrangeBy" -string "none"

echo "✅ 脚本执行完毕。部分设置需要重启程序或注销后生效。"
