# mac-bootstrap

macOS（Apple Silicon）个人环境初始化仓库：一条命令装好工具、部署 dotfile 软链。可反复执行。

## 技术栈

| 层 | 工具 | 说明 |
| --- | --- | --- |
| 包管理 | Homebrew | Apple Silicon 路径固定为 `/opt/homebrew` |
| 语言运行时 | mise | 管理 `node 26`、`python 3.14`（见 `config/mise.toml`） |
| Python | uv | Python 依赖 / 工具管理，zsh 中挂载 shell completion |
| 终端 | Rex | 主题 `catppuccin-mocha`；Ghostty 配置仅作存档，默认不启用 |
| Shell | zsh | powerlevel10k + autosuggestions + syntax-highlighting + zoxide + forgit |

配色统一 Catppuccin Mocha（eza、bat、delta、Rex、zed、zsh 高亮一致）。

## 使用

```zsh
git clone https://github.com/zpkx/mac-bootstrap.git
cd mac-bootstrap
chmod +x bootstrap.sh
./bootstrap.sh
```

装完重开终端。

## bootstrap.sh 做了什么

1. 检查 Xcode Command Line Tools（缺失则触发安装并退出，需重跑）。
2. 安装 Homebrew（已装则跳过），加载 brew 环境。
3. `brew bundle --file ./Brewfile` 安装全部 formula / cask。
4. 克隆 powerlevel10k 到 `~/powerlevel10k`（已存在则跳过）。
5. 把 `config/` 下的配置软链到 `~` 和 `~/.config`，随后 `mise install` 安装全局语言版本。

软链规则：目标已是软链则跳过；目标已存在且是真实文件时只告警不覆盖，需自行备份。

## 目录结构

```text
bootstrap.sh        # 唯一入口：装包 + 部署软链
Brewfile            # 所有 formula / cask 的唯一真源
config/             # 唯一 dotfile 源目录
  .zshrc            # zsh 主配置（source 顺序是硬约束）
  .p10k.zsh         # powerlevel10k 主题配置
  .gitconfig        # git + delta（catppuccin-mocha）
  mise.toml         # 全局语言版本
  eza/theme.yml     # eza 主题
  ghostty/config    # Ghostty 配置（存档，未启用）
  rex/              # Rex 配置与主题
  zed/              # Zed settings 与 catppuccin 主题
zsh-bench.sh        # zsh 启动耗时基准（5 次，毫秒）
```

## 常用命令

```zsh
./bootstrap.sh                              # 全量初始化 / 重新部署软链
brew bundle --verbose --file ./Brewfile     # 仅装包
./zsh-bench.sh                              # zsh 启动耗时
```

## 约定

- 装包只改 `Brewfile`，再重跑 `./bootstrap.sh`；不要手动 `brew install`。
- 改配置只改 `config/` 下的文件，不要改 `~` 下的目标（那是软链，会漂移）。映射关系以 `bootstrap.sh` 中的 `link_file` 调用为准。
- `.zshrc` 的 source 顺序是硬约束：brew → mise → compinit → uv completion → git/forgit → autosuggestions → p10k → zoxide → 语法高亮必须最后。自定义 alias / PATH / 函数追加到文件末尾「13. 你的自定义」区块。
- 启动性能是显式目标：重型初始化走 `~/.cache/zsh` 缓存，改完用 `./zsh-bench.sh` 验收。
