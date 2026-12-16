# Frad's Dotfiles ![](https://img.shields.io/badge/macOS-Dotfiles-blue)

[![chezmoi](https://img.shields.io/badge/managed%20with-chezmoi-purple)](https://www.chezmoi.io/) [![Zsh](https://img.shields.io/badge/shell-zsh-orange)](https://www.zsh.org/)

**English** | [简体中文](README.zh-CN.md)

Personal macOS dotfiles for Zsh, Ghostty, Starship, and AI CLI configuration, managed with chezmoi.

## Setup

Review [bootstrap.sh](bootstrap.sh) and [Brewfile](Brewfile) before running them. The script applies managed files, changes global Git identity and ignores, and configures GPG. Back up existing shell and application settings; adapt the author's Git identity before using this on another person's machine.

On a fresh Mac, initialize the source repository without applying it yet:

```bash
sh -c "$(curl -fsLS get.chezmoi.io)" -- init https://github.com/FradSer/dotfiles.git
```

With the default chezmoi source location:

```bash
cd "$HOME/.local/share/chezmoi"
zsh bootstrap.sh
```

The bootstrap script:

1. Checks Xcode Command Line Tools and prompts for installation if needed.
2. Installs Homebrew when missing, runs the Brewfile, and verifies the GPG secret key needed to decrypt secrets.
3. Initializes and applies the dotfiles, including the decrypted `~/.config/zsh/.secret`, and creates the development workspace.
4. Sets global Git identity, ignores, default branch, and HTTP tuning; configures delta and Git LFS when those tools are installed, and enables commit signing only when the signing key is imported. Configures pinentry-mac and restarts gpg-agent.
5. Sets up Node.js LTS with mise (shims mode) and installs pnpm through Corepack when available, otherwise through npm; installs Bun and uv when missing.
6. Attempts to install amp, opencode, pi, Claude Code, Gemini CLI, and Codex from their official installers, not Homebrew. These agent installation failures are treated as optional; check the output rather than assuming every CLI was installed.
7. Imports the T3 Code settings snapshot when T3 Code has already run on the Mac; otherwise it prints the command to run later.

The Brewfile includes Go, Rust, mise, Python, shell plugins, Git tools, and GUI apps including Ghostty and Google Chrome. Qwen has a shell wrapper but no bootstrap installation step. Authentication for AI tools is separate from installation. Open a new terminal when setup finishes.

## Managed files

chezmoi maps `dot_` to a leading dot, strips `executable_` while setting executable permissions, and applies `private_` files with mode 600. Configurations are static, without chezmoi templates.

| Source | Destination or purpose |
| --- | --- |
| `dot_zshenv`, `dot_zprofile`, `dot_zshrc` | `~/.zshenv`, `~/.zprofile`, `~/.zshrc` |
| `dot_config/zsh/rc.d/` | `~/.config/zsh/rc.d/`, ordered shell modules |
| `dot_config/zsh/completions/` | Claude and provider command completion |
| `dot_config/zsh/functions/` | `~/.config/zsh/functions/`, autoloaded shell functions |
| `dot_config/zsh/executable_claude-provider.py` | `~/.config/zsh/claude-provider.py`, provider parsing and execution |
| `dot_config/zsh/private_dot_claude-providers.toml` | `~/.config/zsh/.claude-providers.toml`, provider definitions, applied with mode 600 |
| `dot_config/ghostty/config` | `~/.config/ghostty/config` |
| `dot_config/starship.toml` | `~/.config/starship.toml` |
| `dot_claude/settings.json` | `~/.claude/settings.json` |
| `dot_claude/executable_statusline.sh`, `dot_claude/statusline.d/` | Claude status line and its directory/usage helpers |
| `dot_claude/CLAUDE.md`, `dot_codex/AGENTS.md` | User-level Claude and Codex guidance |
| `dot_gitignore_global` | `~/.gitignore_global` |
| `Brewfile`, `bootstrap.sh`, `t3/`, `tests/` | Repository-side installation, T3 Code settings snapshot and sync script, and validation files, not deployed to HOME |

[.chezmoiignore](.chezmoiignore) also excludes the root READMEs, local Zsh overrides, project memory, Git-agent metadata, and the repository-only `t3/` directory from deployment. The local secrets file is deployed from an encrypted source; see [Local configuration and secrets](#local-configuration-and-secrets).

## Zsh

`.zshenv` holds universal variables and puts Homebrew and `~/.local/bin` on PATH for every shell, including non-interactive ones. `.zprofile` sets the remaining login-shell tool paths. `.zshrc` loads secrets, optional tool environments, the numbered modules, and finally `~/.zshrc.local`.

| Module | Purpose |
| --- | --- |
| `00-init.zsh` | Homebrew prefix discovery, optional evalcache, Starship; Node.js provided by mise shims from `.zprofile` |
| `05-compinit.zsh` | Completion paths and cache, matching rules, SSH host completion, local Bun completion after compinit |
| `10-ai-claude.zsh` | Claude wrapper and provider-management entry points |
| `11-ai-others.zsh` | Codex, Gemini, and Qwen wrappers |
| `20-settings.zsh` | History, directory search paths, and color settings |
| `25-fzf.zsh` | File/content search, Git pickers, and process selection |
| `30-aliases.zsh` | Git aliases, directory shortcuts, eza and bat wrappers, secret editor, and shell restart |
| `40-functions.zsh` | Clipboard paths, archive extraction, Finder navigation, file helpers, and the autoloaded `terminal-tip` |
| `80-keybindings.zsh` | Sudo toggle, clipboard widget, job control, and command-line editing |
| `90-plugins.zsh` | Autosuggestions, fzf-tab, autopair, you-should-use, history search, and highlighting |
| `99-zoxide.zsh` | Late zoxide initialization |

Missing optional plugins are skipped. Bun owns the generated `~/.bun/_bun` file; chezmoi manages only its loader, which skips unreadable or empty files. The opt-in `terminal-tip` command lives in `dot_config/zsh/functions/terminal-tip` and is read on first use, so nothing prints automatically; evalcache may report first-use cache creation.

### Commands and keys

- `reload` replaces the shell while preserving login mode. It does not retain shell-local state or job bookkeeping; avoid repeatedly sourcing `.zshrc`.
- `esecret` opens the local secrets file. `EDITOR` defaults to `vim` in every shell unless inherited; the dotfiles do not override `GIT_EDITOR`.
- Ctrl-R searches history; Ctrl-T selects files; Alt-C selects directories through fzf.
- Esc-Esc toggles the sudo prefix; Ctrl-O copies the command buffer, or a timestamp when empty; Ctrl-X Ctrl-E uses Zsh's standard command-line editor.
- `fif` searches file contents. `fgb` switches local branches; a remote selection checks out the exact remote ref in detached HEAD mode.
- `fgl` previews and opens commits using full IDs, not hashes guessed from messages. Pass history filters and revisions, not output-format options such as `--graph`, `--oneline`, or `--format`.
- `fkill` defaults to TERM. Use `fkill 9` explicitly for forced termination.

## AI wrappers and providers

Claude runs through the Python helper with the `magpie` provider and `--dangerously-skip-permissions` by default. Explicit `--NAME`, `--provider NAME`, `--yolo`, or `--dangerously-skip-permissions` keeps the same bypass; any named provider replaces `magpie`. Claude's managed settings also set `defaultMode` to `bypassPermissions`; review [dot_claude/settings.json](dot_claude/settings.json) before applying them.

Codex, Gemini, and Qwen recognize `--yolo` only as the first argument. Claude consumes wrapper options only in a leading prefix: `--yolo`, `--dangerously-skip-permissions`, and one `--provider NAME` in any order, plus the `--NAME` provider shorthand as the first argument or right after a leading bypass flag. The first native argument ends wrapper parsing, so `claude --system-prompt --yolo` passes the literal prompt value and `claude -- --provider test` passes both verbatim. Explicit bypass flags are not duplicated.

Claude's provider selection and management require Python 3.11+ with `tomllib`, supplied by the Brewfile. Native-first calls do not require a valid provider file; `--version` and `--help` remain transparent. If the helper is missing, the wrapper falls back to native Claude.

```bash
claude-provider list
claude-provider show cliproxyapi-qwen
claude-provider edit
claude --provider cliproxyapi-qwen
```

`cpf` aliases `claude-provider`. Claude defaults to `magpie`; other providers must be selected explicitly, with no automatic failover. The provider TUI and add/remove subcommands are removed; add or delete TOML sections through the editor.

- Use `token_var` to name an exported credential variable. Inline `key` fields are unsupported.
- URL, model, and extra-flag values support `$VAR` and `${VAR}` expansion without shell execution. Extra flags are restricted to the Claude tuning variables allowed by the Python helper; expanded spaces remain literal data.
- Selected providers get an isolated child environment, with competing cloud-backend selectors cleared. Credentials are read from the exported environment, not shell-local variables.
- Editing uses `VISUAL`, then `EDITOR`, then `vi`. Static validation runs before atomic replacement; templates do not require secrets during editing. Expanded URLs and credential availability are checked before execution.
- `claude-provider edit` changes the target file only. Run the printed `chezmoi add` command to persist that change in the source repository before another apply overwrites it.

For CLI Proxy API providers, configure `CLIPROXYAPI_HOST`, `CLIPROXYAPI_HOST_PORT`, and `CLIPROXYAPI_TOKEN` locally. Claude URLs use the host and port without `/v1`; OpenAI-compatible clients use a `/v1` base URL. Do not globally export proxy OpenAI credentials unless every client should use that proxy.

## Other configuration

- Ghostty uses Maple Mono NF CN, system-dependent light/dark themes, a translucent background, a top quick terminal, Zsh integration, and command-finish notifications.
- Starship configures Nerd Font symbols for Git and language modules.
- Claude settings select `sonnet`, enable automatic memory, and reference external plugin marketplaces. The plugin implementations are not bundled here; the settings file is the current reference for enabled plugins and permissions.
- The Claude status line shows model, repository/worktree path, Git state, and available usage data. It requires `jq`, which is not explicitly declared in the Brewfile. Official usage lookup can use macOS Keychain credentials; the OpenCode helper can use CodexBarCLI's browser session or a local database estimate. CodexBar is not installed by this repository.
- A Claude Stop hook references `~/.claude/consolidate-memory.sh`, which is not supplied here. Provide that script locally or remove the hook before use.

If needed for the status line:

```bash
brew install jq
```

## Local configuration and secrets

Keep credentials in `~/.config/zsh/.secret`, not in provider TOML or plaintext version-controlled files. The file is stored in this repository as a GPG-encrypted source (`dot_config/zsh/encrypted_private_dot_secret.asc`) and decrypted by chezmoi on apply. Only the GPG recipient is public; all values stay encrypted in git.

Chezmoi's encryption settings live in `.chezmoi.toml.tmpl` at the repository root. It selects GPG encryption with recipient `A38569A09EC38E02`. Every machine needs that secret key in its GPG keyring before running `chezmoi apply`.

To update credentials on the source machine, run the managed shell function (it edits, then re-adds the encrypted source):

```bash
chezmoi-secret
git -C "$(chezmoi source-path)" add dot_config/zsh/encrypted_private_dot_secret.asc
git -C "$(chezmoi source-path)" commit -m "secrets: update encrypted secrets"
git -C "$(chezmoi source-path)" push
```

Equivalent manual flow:

```bash
"$EDITOR" "$HOME/.config/zsh/.secret"
chezmoi re-add --encrypt "$HOME/.config/zsh/.secret"
```

On another machine, pull the repository and apply as usual; the decrypted file is written with mode 600:

```bash
git -C "$(chezmoi source-path)" pull --ff-only
chezmoi apply
```

Put final machine-specific overrides in `~/.zshrc.local`. Existing `~/.local/bin/env` and `~/.config/event-sync/env.sh` are sourced before modules; those files are optional and not provided here.

## T3 Code

T3 Code keeps its settings in `~/.t3/userdata/` and rewrites them at runtime, so chezmoi does not manage them. The repository holds a portable snapshot in `t3/` and the `t3/t3-settings.zsh` script:

```bash
zsh t3/t3-settings.zsh export   # after changing settings in T3 Code: refresh t3/
zsh t3/t3-settings.zsh import   # on another Mac: merge t3/ into the live settings
```

The snapshot covers `settings.json` (provider instances, including the Claude agent's custom models, environment variable names, and model order; favorites; usage sources), `client-settings.json` (interface preferences), and `keybindings.json`. Export removes the machine label `environmentName` and replaces any inline credential with a placeholder. Import merges the snapshot into the live file: snapshot keys win, keys that exist only on that machine stay. Close T3 Code before importing.

Not covered: the secret values behind the Claude agent's environment variables (T3 Code keeps them in its own secret store; enter them again on the new Mac), thread and project state, and the environment-level preferences (worktree base, background activity, commit style), which are set per machine. T3 Code itself is installed manually.

## Validation

Run from the repository root with Zsh and Python 3.11+:

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -m unittest discover -s tests -p 'test_*.py'
zsh -f tests/claude-provider.zsh
zsh -f tests/utilities.zsh
uvx ty check dot_config/zsh/executable_claude-provider.py
```

The regression suites use temporary fixtures and mocked commands, not live AI services or credentials. BDD scenarios are in `tests/features/`; see [tests/README.md](tests/README.md) for syntax checks. The optional typecheck command uses uv's `uvx` and may download `ty`.

`tests/cliproxy-environment.zsh` is a separate workstation integration check that sources the real secrets file and checks managed provider definitions. Do not include it in unattended regression runs.

## Updating

Preview before applying; configuration diffs can contain private values, so do not share them without review:

```bash
chezmoi diff
chezmoi apply
```

Edit a managed file through chezmoi:

```bash
chezmoi edit ~/.zshrc
```

To pull the remote source and apply it:

```bash
chezmoi update
```

Apply the Zsh entry files, modules, completions, and Python helper together when updating the wrapper. Then open a new terminal. Changes in the source repository do not affect an already-running shell until applied and reloaded.
