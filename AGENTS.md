# AGENTS.md

本文件只补充 agent 需要额外遵守的约束。仓库用途、技术栈、初始化流程、目录结构、软链规则与常用命令均以 `README.md` 为准，不在此重复。

## 约束

- 只面向 Apple Silicon；Homebrew 路径固定 `/opt/homebrew`，脚本 `set -euo pipefail` 并用 `$SCRIPT_DIR` 相对定位，勿写死绝对路径，也不要为 Intel Mac / Linux 增加兼容分支。
- 装包只改 `Brewfile` 再重跑 `./bootstrap.sh`，不要手动 `brew install`；新能力须落在现有工具链（brew / mise / uv / Rex / zsh）内，不引入第二套包管理器或第二套 shell 框架。
- 只改 `config/` 下的源文件，不要改 `~` 下的目标（软链会漂移）；新增 dotfile 时同步在 `links.zsh` 的 `link_file` 调用中登记。
- 改 `.zshrc` 必须保持既有 source 顺序（语法高亮最后），自定义项只放末尾「13. 你的自定义」区块；新增重型初始化要走 `~/.cache/zsh` 缓存，并用 `./zsh-bench.sh` 验收首屏、首条命令、后续命令与输入延迟，同时核对插件检测结果。
- `vendor/zsh-bench` 是固定提交的 Git 子模块，只通过 `./zsh-bench.sh` 运行测试以隔离历史记录。不要直接修改子模块源码或随常规升级移动版本指针。
- 配色统一 Catppuccin Mocha，新增工具的主题/配色默认对齐，不要引入第二套配色。
- 保持 Ghostty 处于存档未启用状态（终端由 Rex 替代），除非用户明确要求启用。
- 提交信息：`.trae/rules/git-commit-message.md` 目前是空模板，没有实质规则，沿用历史风格——Conventional Commits 前缀（`feat:` / `fix:` / `build:` / `chore:`）+ 中文描述。不要修改该规则文件去「补齐」它。

## 注意

- `config/rex/themes/catppuccin-mocha.conf` 是供 Rex 手动导入的 Ghostty 格式主题，勿自动部署或加载。
- 首次运行缺 Xcode Command Line Tools 时脚本会主动退出，需装完后重跑，这是预期行为而非 bug。
