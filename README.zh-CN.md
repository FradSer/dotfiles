# Frad's Dotfiles ![](https://img.shields.io/badge/macOS-Dotfiles-blue)

[![chezmoi](https://img.shields.io/badge/managed%20with-chezmoi-purple)](https://www.chezmoi.io/) [![Zsh](https://img.shields.io/badge/shell-zsh-orange)](https://www.zsh.org/)

[English](README.md) | **简体中文**

个人 macOS dotfiles，使用 chezmoi 管理 Zsh、Ghostty、Starship 和 AI CLI 配置。

## 安装

运行前请检查 [bootstrap.sh](bootstrap.sh) 和 [Brewfile](Brewfile)。脚本会应用托管文件、修改全局 Git 身份与忽略规则，并配置 GPG。请备份现有 shell 和应用设置；在其他人的机器上使用前，先修改脚本中的作者 Git 身份。

在新 Mac 上初始化源仓库，暂不应用配置：

```bash
sh -c "$(curl -fsLS get.chezmoi.io)" -- init https://github.com/FradSer/dotfiles.git
```

使用 chezmoi 默认源目录时：

```bash
cd "$HOME/.local/share/chezmoi"
zsh bootstrap.sh
```

引导脚本会：

1. 检查 Xcode Command Line Tools，缺失时提示安装。
2. 在缺失时安装 Homebrew，执行 Brewfile，并检查解密 secrets 所需的 GPG 私钥。
3. 初始化并应用 dotfiles，包括解密后的 `~/.config/zsh/.secret`，并创建开发工作目录。
4. 设置全局 Git 身份、忽略规则、默认分支和 HTTP 调优项；在 delta 与 Git LFS 已安装时配置对应设置，仅在签名密钥已导入时启用提交签名。配置 pinentry-mac，并重启 gpg-agent。
5. 通过 mise（shims 模式）配置 Node.js LTS；有 Corepack 时通过它启用 pnpm，否则通过 npm 安装 pnpm；在缺失时安装 Bun 和 uv。
6. 尝试用官方安装器（而不是 Homebrew）安装 amp、opencode、pi、Claude Code、Gemini CLI 和 Codex。这些代理工具的安装失败不会阻止后续步骤，请检查输出，不要假定所有 CLI 都已安装。
7. 在 T3 Code 已运行过的 Mac 上导入 T3 Code 设置快照；否则打印稍后要执行的命令。

Brewfile 包含 Go、Rust、mise、Python、shell 插件、Git 工具，以及 Ghostty、Google Chrome 等 GUI 应用。Qwen 有 shell 包装函数，但没有引导安装步骤。AI 工具的认证需另行完成。安装结束后请打开新终端。

## 托管文件

chezmoi 将 `dot_` 映射为文件名前的点，移除 `executable_` 前缀并设置可执行权限，`private_` 文件则以 600 权限应用。配置均为静态文件，不使用 chezmoi 模板。

| 源文件 | 目标位置或用途 |
| --- | --- |
| `dot_zshenv`, `dot_zprofile`, `dot_zshrc` | `~/.zshenv`, `~/.zprofile`, `~/.zshrc` |
| `dot_config/zsh/rc.d/` | `~/.config/zsh/rc.d/`，按顺序加载的 shell 模块 |
| `dot_config/zsh/completions/` | Claude 与 provider 管理命令的补全 |
| `dot_config/zsh/functions/` | `~/.config/zsh/functions/`，按需自动加载的 shell 函数 |
| `dot_config/zsh/executable_claude-provider.py` | `~/.config/zsh/claude-provider.py`，provider 解析与执行 |
| `dot_config/zsh/private_dot_claude-providers.toml` | `~/.config/zsh/.claude-providers.toml`，provider 定义，以 600 权限应用 |
| `dot_config/ghostty/config` | `~/.config/ghostty/config` |
| `dot_config/starship.toml` | `~/.config/starship.toml` |
| `dot_claude/settings.json` | `~/.claude/settings.json` |
| `dot_claude/executable_statusline.sh`, `dot_claude/statusline.d/` | Claude 状态栏及目录、用量辅助脚本 |
| `dot_claude/CLAUDE.md`, `dot_codex/AGENTS.md` | 用户级 Claude 和 Codex 指引 |
| `dot_gitignore_global` | `~/.gitignore_global` |
| `Brewfile`, `bootstrap.sh`, `t3/`, `tests/` | 仓库内的安装、T3 Code 设置快照与同步脚本、验证文件，不部署到 HOME |

[.chezmoiignore](.chezmoiignore) 还将根目录 README、本机 Zsh 覆盖配置、项目记忆、Git-agent 元数据，以及仅供仓库使用的 `t3/` 目录排除在部署范围之外。本机 secrets 文件由加密源文件部署，参见[本机配置与 secrets](#本机配置与-secrets)。

## Zsh

`.zshenv` 保存通用变量，并为所有 shell（包括非交互 shell）把 Homebrew 和 `~/.local/bin` 加入 PATH。`.zprofile` 配置其余的登录 shell 工具路径。`.zshrc` 依次加载 secrets、可选工具环境、编号模块，最后加载 `~/.zshrc.local`。

| 模块 | 用途 |
| --- | --- |
| `00-init.zsh` | 检测 Homebrew 路径，初始化可选 evalcache 和 Starship；Node.js 由 `.zprofile` 中的 mise shims 提供 |
| `05-compinit.zsh` | 补全路径与缓存、匹配规则、SSH 主机补全，在 compinit 后加载本机 Bun 补全 |
| `10-ai-claude.zsh` | Claude 包装函数与 provider 管理入口 |
| `11-ai-others.zsh` | Codex、Gemini 和 Qwen 包装函数 |
| `20-settings.zsh` | 历史记录、目录搜索路径和颜色设置 |
| `25-fzf.zsh` | 文件与内容搜索、Git 选择器和进程选择 |
| `30-aliases.zsh` | Git 别名、目录快捷方式、eza 与 bat 包装函数、secrets 编辑与 shell 重启 |
| `40-functions.zsh` | 路径复制、归档解压、Finder 导航、文件辅助函数，以及自动加载的 `terminal-tip` |
| `80-keybindings.zsh` | sudo 切换、剪贴板组件、任务控制和命令行编辑 |
| `90-plugins.zsh` | 自动建议、fzf-tab、autopair、you-should-use、历史搜索和语法高亮 |
| `99-zoxide.zsh` | 最后初始化 zoxide |

缺失的可选插件会被跳过。生成的 `~/.bun/_bun` 文件由 Bun 管理；chezmoi 只管理加载入口，文件不可读或为空时跳过。按需执行的 `terminal-tip` 命令位于 `dot_config/zsh/functions/terminal-tip`，首次调用时才读取，因此不会自动输出；evalcache 首次创建缓存时可能显示消息。

### 命令与快捷键

- `reload` 替换当前 shell，并保留登录模式；不会保留 shell 本地状态或任务记录。不要反复 source `.zshrc`。
- `esecret` 打开本机 secrets 文件。未继承其他设置时，`EDITOR` 在所有 shell 中默认为 `vim`；dotfiles 不覆盖 `GIT_EDITOR`。
- Ctrl-R 搜索历史；Ctrl-T 选择文件；Alt-C 通过 fzf 选择目录。
- Esc-Esc 切换 sudo 前缀；Ctrl-O 复制命令缓冲区，为空时复制时间戳；Ctrl-X Ctrl-E 使用 Zsh 标准命令行编辑器。
- `fif` 搜索文件内容。`fgb` 切换本地分支；选择远程分支时，以 detached HEAD 模式检出准确的远程引用。
- `fgl` 用完整提交 ID 预览和打开提交，不从说明文字中猜测 hash。可传历史筛选条件和版本范围，不要传 `--graph`、`--oneline`、`--format` 等输出格式选项。
- `fkill` 默认发送 TERM。需要强制终止时显式使用 `fkill 9`。

## AI 包装函数与 provider

Claude 默认通过 Python 工具使用 `magpie` provider 和 `--dangerously-skip-permissions`。显式传入 `--NAME`、`--provider NAME`、`--yolo` 或 `--dangerously-skip-permissions` 时仍保持绕过权限；指定的 provider 会替换 `magpie`。托管 Claude 设置的 `defaultMode` 也设为 `bypassPermissions`；应用前请检查 [dot_claude/settings.json](dot_claude/settings.json)。

Codex、Gemini 和 Qwen 只识别第一个参数位置的 `--yolo`。Claude 只在命令开头解析包装选项：`--yolo`、`--dangerously-skip-permissions` 和一个 `--provider NAME` 可按任意顺序排列；`--NAME` provider 简写只识别第一个参数位置，或紧跟在开头的绕过参数之后。遇到第一个原生参数后停止解析包装选项，因此 `claude --system-prompt --yolo` 会原样传递提示词值，`claude -- --provider test` 会原样传递两个参数。显式绕过参数不会重复添加。

Claude 的 provider 选择与管理需要带有 `tomllib` 的 Python 3.11+，由 Brewfile 提供。以原生参数开头的调用不需要有效的 provider 文件；`--version` 和 `--help` 保持原生行为。如果工具缺失，包装函数退回原生 Claude。

```bash
claude-provider list
claude-provider show cliproxyapi-qwen
claude-provider edit
claude --provider cliproxyapi-qwen
```

`cpf` 是 `claude-provider` 的别名。Claude 默认使用 `magpie`，其他 provider 必须显式选择，不会自动故障转移。provider TUI 和 add/remove 子命令已移除；请通过编辑器增删 TOML 配置段。

- 使用 `token_var` 指定已导出的凭证变量名，不支持内联 `key` 字段。
- URL、模型和额外参数值支持 `$VAR` 与 `${VAR}` 展开，不执行 shell 命令。额外参数仅限 Python 工具允许的 Claude 调优变量，展开后的空格保持为普通数据。
- 选中的 provider 使用隔离的子进程环境，并清除其他云后端选择开关。凭证从导出的环境中读取，不通过 shell 局部变量解析。
- 编辑器依次取自 `VISUAL`、`EDITOR`、`vi`。静态验证通过后才会原子替换文件；编辑模板时不要求提供 secrets。执行前再检查展开后的 URL 和凭证是否可用。
- `claude-provider edit` 只修改目标文件。请执行其输出的 `chezmoi add` 命令，将改动收回源仓库，避免被之后的 apply 覆盖。

使用 CLI Proxy API provider 时，请在本机配置 `CLIPROXYAPI_HOST`、`CLIPROXYAPI_HOST_PORT` 和 `CLIPROXYAPI_TOKEN`。Claude URL 使用不带 `/v1` 的主机与端口；兼容 OpenAI 的客户端使用带 `/v1` 的 base URL。除非所有客户端都应使用该代理，否则不要全局导出代理的 OpenAI 凭证。

## 其他配置

- Ghostty 使用 Maple Mono NF CN、随系统切换的明暗主题、半透明背景、顶部快速终端、Zsh 集成和命令完成通知。
- Starship 为 Git 和语言模块配置 Nerd Font 符号。
- Claude 设置选择 `sonnet`、启用自动记忆，并引用外部插件市场。仓库不包含这些插件的实现；当前启用的插件和权限以设置文件为准。
- Claude 状态栏显示模型、仓库或 worktree 路径、Git 状态及可用的用量数据。它需要 `jq`，但 Brewfile 未显式声明该依赖。官方用量查询可能使用 macOS Keychain 凭证；OpenCode 辅助脚本可以使用 CodexBarCLI 的浏览器会话或本机数据库估算。仓库不安装 CodexBar。
- Claude 的一个 Stop hook 引用了 `~/.claude/consolidate-memory.sh`，仓库不提供该脚本。使用前请在本机提供脚本，或移除该 hook。

状态栏需要时可安装：

```bash
brew install jq
```

## 本机配置与 secrets

凭证放在 `~/.config/zsh/.secret` 中，不要写入 provider TOML 或明文版本控制文件。该文件以 GPG 加密源文件（`dot_config/zsh/encrypted_private_dot_secret.asc`）存入本仓库，由 chezmoi 在应用时解密；git 中只有密文，只有 GPG recipient 是公开的。

chezmoi 的加密设置位于仓库根目录的 `.chezmoi.toml.tmpl`，指定 GPG 加密和 recipient `A38569A09EC38E02`。每台机器在 `chezmoi apply` 前都需要把该私钥导入 GPG keyring。

在源机器更新凭证时，运行托管的 shell 函数（会编辑并重新加密写入源文件）：

```bash
chezmoi-secret
git -C "$(chezmoi source-path)" add dot_config/zsh/encrypted_private_dot_secret.asc
git -C "$(chezmoi source-path)" commit -m "secrets: update encrypted secrets"
git -C "$(chezmoi source-path)" push
```

等价的手动流程：

```bash
"$EDITOR" "$HOME/.config/zsh/.secret"
chezmoi re-add --encrypt "$HOME/.config/zsh/.secret"
```

在其他机器上拉取仓库后照常应用，解密文件会以 600 权限写入：

```bash
git -C "$(chezmoi source-path)" pull --ff-only
chezmoi apply
```

最终的机器专属覆盖设置放在 `~/.zshrc.local`。已有的 `~/.local/bin/env` 和 `~/.config/event-sync/env.sh` 会在模块之前加载；它们是可选文件，不由本仓库提供。

## T3 Code

T3 Code 的设置位于 `~/.t3/userdata/`，并会在运行时重写，因此不由 chezmoi 管理。仓库在 `t3/` 保存一份可移植快照，并提供 `t3/t3-settings.zsh`：

```bash
zsh t3/t3-settings.zsh export   # 在 T3 Code 中修改设置后：刷新 t3/
zsh t3/t3-settings.zsh import   # 在另一台 Mac 上：把 t3/ 合并进本机设置
```

快照包含 `settings.json`（provider 实例，含 Claude agent 的自定义模型、环境变量名和模型顺序；收藏；用量来源）、`client-settings.json`（界面偏好）和 `keybindings.json`。导出会去掉机器标签 `environmentName`，并把任何内联凭据替换为占位符。导入会把快照合并进本机文件：快照中的键优先生效，只存在于本机的键保留。导入前请先关闭 T3 Code。

不包含的内容：Claude agent 环境变量背后的密钥值（T3 Code 存在自己的密钥库中，需在新 Mac 上重新填写）、线程与项目状态，以及环境级偏好（worktree 基准、后台活动、提交风格），这些需要在每台机器上单独设置。T3 Code 本身需手动安装。

## 验证

在仓库根目录运行，需要 Zsh 和 Python 3.11+：

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -m unittest discover -s tests -p 'test_*.py'
zsh -f tests/claude-provider.zsh
zsh -f tests/utilities.zsh
uvx ty check dot_config/zsh/executable_claude-provider.py
```

回归测试使用临时测试文件和模拟命令，不调用真实 AI 服务或使用真实凭证。BDD 场景位于 `tests/features/`；语法检查命令见 [tests/README.md](tests/README.md)。可选的类型检查通过 uv 的 `uvx` 执行，可能下载 `ty`。

`tests/cliproxy-environment.zsh` 是单独的工作站集成检查，会加载真实 secrets 文件并检查托管 provider 定义。不要将它加入无人值守的回归测试。

## 更新

先预览，再应用。配置差异可能包含私密值，未经检查不要分享：

```bash
chezmoi diff
chezmoi apply
```

通过 chezmoi 编辑托管文件：

```bash
chezmoi edit ~/.zshrc
```

拉取远程源仓库并应用：

```bash
chezmoi update
```

更新包装函数时，应一起应用 Zsh 入口文件、模块、补全和 Python 工具，然后打开新终端。源仓库的改动不会立即影响已运行的 shell，需先应用并重新加载。
