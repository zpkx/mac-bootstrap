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

装完重开终端。Orca 由 Brewfile 通过 `stablyai/orca` 安装和管理。

可选运行 `./agents.sh`，用原生安装器补装 Claude Code、Codex 和 TRAE CLI。加 `--upgrade` 会重新运行这三个安装器。脚本逐项验证版本，下载、安装或验证失败时立即退出。

## bootstrap.sh 做了什么

1. 检查 Xcode Command Line Tools（缺失则触发安装并退出，需重跑）。
2. 安装 Homebrew（已装则跳过），加载 brew 环境。
3. `brew bundle install --no-upgrade --file ./Brewfile` 补装缺失的 formula / cask。
4. 初始化 `vendor/zsh-bench` 子模块并检出主仓库记录的提交。克隆 powerlevel10k 到 `~/powerlevel10k`（已有安装会检查主题入口和核心脚本）。
5. 把 `config/` 下的配置软链到 `~` 和 `~/.config`，确认全局 mise 软链无冲突后，在用户主目录上下文安装语言运行时。

软链规则：缺失时创建，失效时自动修复，指向正确时跳过。若已有文件、目录或指向其他有效目标的软链，则告警并保留原状。

Rex 主题需在应用内手动导入 [Catppuccin Mocha](config/rex/themes/catppuccin-mocha.conf)（Ghostty 格式）。初始化脚本不部署 Rex 配置。

Git 的 delta 配色定义在 `config/.gitconfig` 的 `[delta "catppuccin-mocha"]` 中。语法主题使用 Catppuccin Mocha，增删行使用深色背景和局部高亮。`doctor.sh` 检查时会临时排除 `BAT_THEME`，验证 delta 能独立加载配色。

## 版本升级

日常部署执行 `./bootstrap.sh`。需要主动升级时执行 `./bootstrap.sh --upgrade`，完成后可用 `./doctor.sh` 验证。两个模式都会部署软链。

| 工具 | 默认部署 | 加 `--upgrade` |
| --- | --- | --- |
| Homebrew | 补装缺项，安装依赖时仍可能触发必要升级 | 通过 Brew Bundle 升级 Brewfile 中可更新的软件 |
| Powerlevel10k | 缺失时浅克隆，已有安装只检查文件 | 对脚本克隆的官方 HTTPS 仓库执行快进更新 |
| mise | 安装缺失的运行时 | 仅升级 `config/mise.toml` 中声明的工具，保留旧版本，不改版本范围 |
| 原生 CLI | 由 `./agents.sh` 单独管理 | 需单独运行 `./agents.sh --upgrade` |

Node 跟随 26.x，Python 跟随 3.14.x。跨版本升级需先修改 `config/mise.toml`。Powerlevel10k 更新要求 `master` 分支、工作区干净且可快进。遇到自定义来源、本地修改或分叉时脚本会停止，先前完成的软件升级不会回滚。

## 环境健康检查

运行 `./doctor.sh` 检查架构、Xcode CLI tools、Homebrew、软链、mise 运行时、Shell 插件和主题。可以从任意目录调用。脚本不会安装、升级或修复配置，mise 查询产生的状态和缓存会随临时目录清理。

- `[FAIL]` 表示环境缺项、软链异常或运行时版本不匹配。存在失败时退出码为 1。缺失或失效的软链可通过重跑 `./bootstrap.sh` 修复，已有文件和指向其他有效目标的软链需自行确认。
- `[WARN]` 表示主题配置或检查范围需要确认。只有提醒时退出码为 0。Rex 仅检查导入源文件，无法判断应用内是否已导入。
- 软件检查按当前 Brewfile 的单行双引号声明读取本机 tap 目录、formula 的 opt 链接和 cask 元数据。它不检查更新或应用能否启动。可选的原生 CLI 不计入检查。

## 目录结构

```text
bootstrap.sh        # Homebrew 装包 + 部署软链
doctor.sh           # 只读环境健康检查
links.zsh           # 部署与检查共用的软链映射
agents.sh           # 可选的原生 CLI 安装入口
installer.zsh       # 两个入口共用的下载与执行函数
Brewfile            # 所有 formula / cask 的唯一真源
config/             # 唯一 dotfile 源目录
  .zshrc            # zsh 主配置（source 顺序是硬约束）
  .p10k.zsh         # powerlevel10k 主题配置
  .gitconfig        # git + delta（catppuccin-mocha）
  mise.toml         # 全局语言版本
  eza/theme.yml     # eza 主题
  ghostty/config    # Ghostty 配置（存档，未启用）
  rex/              # 供 Rex 手动导入的主题
  zed/              # Zed settings 与 catppuccin 主题
vendor/zsh-bench/   # romkatv/zsh-bench 子模块
zsh-bench.sh        # 交互延迟测试入口
```

## 常用命令

```zsh
./doctor.sh                                 # 检查本机环境
./bootstrap.sh                              # 全量初始化 / 重新部署软链
./bootstrap.sh --upgrade                    # 部署并主动升级
brew bundle install --no-upgrade --file ./Brewfile  # 仅补装缺项
./zsh-bench.sh                              # Zsh 交互延迟
```

## Zsh 交互基准

`./zsh-bench.sh` 调用 [romkatv/zsh-bench](https://github.com/romkatv/zsh-bench)，需要 Zsh 5.8 及以上作为登录 Shell。先部署本仓库的 `.zshrc`，再通过封装脚本运行。测试子进程会取消设置 `HISTFILE`，避免模拟命令写入共享历史。日常终端不受影响。

```zsh
./zsh-bench.sh                # 默认登录 Shell，16 轮，模拟含文件的 Git 仓库
./zsh-bench.sh 20             # 等价于 --iters 20
./zsh-bench.sh --git no       # 普通目录
./zsh-bench.sh --git empty    # 空 Git 仓库
./zsh-bench.sh --git yes      # 含文件的 Git 仓库
./zsh-bench.sh --raw          # 查看各轮原始数据
```

对比相同版本、终端和参数下的首屏提示符（`first_prompt_lag_ms`）、首条命令（`first_command_lag_ms`）、后续命令（`command_lag_ms`）和输入延迟（`input_lag_ms`）。`exit_time_ms` 包含启动和退出开销。默认输出各项最小值，不能直接与旧脚本的中位数比较。检查补全、高亮和自动建议检测结果。普通目录没有 Git 提示符是预期行为。

### 跨机器性能记录

成功测试后，脚本会在 `benchmarks/zsh/<机器标签>/` 下生成以 UTC 时间命名的 JSON 文件。机器标签依次取 Git 本地配置 `bench.machine`、macOS 的 `LocalHostName`、`hostname -s` 和 Mac 型号。硬件型号始终由 `sysctl -n hw.model` 单独记录。标签会随历史数据提交到 Git。如果主机名包含个人信息、与其他机器重名，或希望改名后仍沿用原标签，可在测试前设置覆盖值，例如 `git config --local bench.machine m5-desk`。此设置保存在当前克隆中。记录包含型号、芯片、macOS、Zsh、仓库提交、工作区状态、工具版本、测试参数、功能检测和各项延迟最小值。不要在标签中使用个人信息。即使使用 `--raw`，也只保存汇总值。

```zsh
./zsh-bench.sh --history                  # 所有机器，按时间倒序
./zsh-bench.sh --compare                  # 默认场景，每台机器最近两次
./zsh-bench.sh --compare --git no -i 20   # 普通目录，20 轮
git add benchmarks/zsh
git commit -m "chore: 记录 Zsh 交互性能基线"
```

测试只写文件，不自动提交或推送。将记录合并到同一分支后再对比。`--compare` 匹配 Git 场景、登录模式和轮数，使用匹配记录中最近一次的工具版本。表中 Prompt、First、Cmd、Input、Exit 单位均为毫秒。提交号后带 `*` 代表测试开始时除基准记录外还有未提交改动。跨机器对比优先选择配置一致、工作区干净的记录。

### 子模块维护

首次克隆可加 `--recurse-submodules`。普通克隆后运行 `./bootstrap.sh` 也会初始化子模块。已有仓库拉取变更后，可单独执行 `git submodule update --init --recursive -- vendor/zsh-bench`。两种 bootstrap 模式都使用主仓库记录的版本，`--upgrade` 不会追踪上游最新提交。

仅在主动更新测试工具时执行 `git submodule update --remote -- vendor/zsh-bench`。检查 `git diff --submodule=log`，运行基准后用 `git add vendor/zsh-bench` 登记新版本，运行 `./doctor.sh` 并提交子模块指针。版本检查以主仓库暂存区为准。

### Zsh 初始化缓存


Homebrew 与 zoxide 的初始化脚本在 `${XDG_CACHE_HOME:-~/.cache}/zsh` 中生成，校验通过后原子替换。设置了 `_ZO_*` 参数时动态初始化 zoxide。uv 优先按需加载 Homebrew 提供的补全文件，缺失时才生成缓存。mise 根据当前环境动态初始化。

## 约定

- Homebrew 装包只改 `Brewfile`，再重跑 `./bootstrap.sh`；不要手动 `brew install`。
- 改配置只改 `config/` 下的文件，不要改 `~` 下的目标（那是软链，会漂移）。映射关系以 `links.zsh` 中的 `link_file` 调用为准。
- `.zshrc` 的 source 顺序是硬约束：brew → mise → compinit → uv completion → git/forgit → autosuggestions → p10k → zoxide → 语法高亮必须最后。自定义 alias / PATH / 函数追加到文件末尾「13. 你的自定义」区块。
- 启动性能是显式目标：重型初始化走 `~/.cache/zsh` 缓存，改完用 `./zsh-bench.sh` 验收。
