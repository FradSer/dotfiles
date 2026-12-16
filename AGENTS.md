# Repository Guidelines

A [chezmoi](https://chezmoi.io) dotfiles repository for macOS. Files here are managed by chezmoi and applied to `$HOME`. The `dot_` prefix maps to `.` (e.g., `dot_zshrc` → `~/.zshrc`), and `dot_config/` maps to `~/.config/`.

## Common Commands

```sh
# Preview what would change before applying to $HOME
chezmoi diff

# Apply changes from this repo to $HOME
chezmoi apply

# Pull latest changes and apply
chezmoi update

# Edit a managed file (opens in $EDITOR, applies on save)
chezmoi edit ~/.zshrc

# Add a new file to be managed
chezmoi add ~/.some-new-config

# Bootstrap a fresh machine
./bootstrap.sh
```

## Architecture and File Conventions

- `dot_*` → `.` prefix in `$HOME` (e.g., `dot_gitignore_global` → `~/.gitignore_global`)
- `executable_*` → file is made executable on apply (e.g., `dot_config/zsh/executable_claude-provider.py`)
- `private_*` → file is applied with mode 600 (e.g., `dot_config/zsh/private_dot_claude-providers.toml`)
- No `.tmpl` files — all configurations are static (no chezmoi templating in use)
- `.chezmoiignore` prevents repo-internal files (`README*`, `bootstrap.sh`, `Brewfile`, `bin/`, `tests/`, `.memory/`, `CLAUDE.md`, `.zshrc.local`, `.git-agent`) from deploying to `$HOME`; the secrets file is deployed from a GPG-encrypted source

### Modular Zsh Configuration

Loaded in numeric order by `dot_zshrc` from `dot_config/zsh/rc.d/`:

| File | Purpose |
|------|---------|
| `00-init.zsh` | Tool init: evalcache, starship prompt; Node.js via mise shims (activated in `dot_zprofile`) |
| `05-compinit.zsh` | Completion initialization, Bun completion hook (`~/.bun/_bun`) |
| `10-ai-claude.zsh` | Claude wrapper, provider TOML loader, completions |
| `11-ai-others.zsh` | Codex / Gemini / Qwen CLI wrappers with explicit `--yolo` execution contract |
| `20-settings.zsh` | Zsh options, history, directory navigation |
| `25-fzf.zsh` | fzf keybindings, widgets, and preview configs |
| `30-aliases.zsh` | Git, system, and navigation aliases |
| `40-functions.zsh` | Shell utility functions (`take`, `copypath`, `mkcd`) and the autoloaded `terminal-tip` |
| `80-keybindings.zsh` | Terminal and ZLE line-editor bindings |
| `90-plugins.zsh` | Zsh plugin loading (autosuggestions, syntax highlighting, fzf-tab) |
| `99-zoxide.zsh` | zoxide (smart `cd`) initialization |

- Completions live in `dot_config/zsh/completions/` (`_claude`, `_claude-provider`, `_cpf`).
- Autoloaded functions live in `dot_config/zsh/functions/`; `40-functions.zsh` registers `terminal-tip`, whose body is read on first use.
- Claude provider management: `dot_config/zsh/executable_claude-provider.py` (Python 3.11+) validates and manages provider definitions in `dot_config/zsh/private_dot_claude-providers.toml` (maps to `~/.config/zsh/.claude-providers.toml`, mode 600).
- Secrets (API keys and tokens) belong in `~/.config/zsh/.secret`, stored in git only as `dot_config/zsh/encrypted_private_dot_secret.asc` and decrypted by chezmoi. Update it with `chezmoi re-add --encrypt ~/.config/zsh/.secret`.

### Key Managed Configs

- `dot_claude/` maps to `~/.claude/`: MCP settings (`settings.json`), custom status line (`executable_statusline.sh`, `statusline.d/`), and global rules (`CLAUDE.md`, `AGENTS.md`)
- `dot_codex/` maps to `~/.codex/`: Global agent engineering guidelines (`AGENTS.md`)
- `dot_config/starship.toml`: Starship prompt configuration
- `dot_config/ghostty/config`: Ghostty terminal configuration
- `dot_gitignore_global`: Global git ignore rules
- `Brewfile`: Homebrew packages, casks, and taps

## Verification Workflows

Run checks from the repository root with `zsh` and Python 3.11+:

```sh
# Run Python unit tests for Zsh startup, edge cases, and provider logic
PYTHONDONTWRITEBYTECODE=1 python3 -m unittest discover -s tests -p 'test_*.py'

# Run standalone Zsh regression suites
zsh -f tests/claude-provider.zsh
zsh -f tests/utilities.zsh

# Syntax-check all managed Zsh configuration and completion files
for file in dot_zshenv dot_zprofile dot_zshrc dot_config/zsh/rc.d/*.zsh dot_config/zsh/functions/* dot_config/zsh/completions/_*; do
  zsh -n "$file" || exit 1
done

# Type-check the Python provider management script
uvx ty check dot_config/zsh/executable_claude-provider.py
```

Inspect differences before committing or applying:
```sh
git diff
chezmoi diff
```

## Decision Boundaries and Safety

- **Safe local workflows (autonomous):**
  - Editing managed configurations, tests, and scripts within this repository.
  - Executing test suites (`unittest`, `zsh -f tests/...`), syntax checks (`zsh -n`), and type checks (`uvx ty check`).
  - Fixing test failures and regressions introduced by local changes.
- **Actions requiring explicit user authorization:**
  - `chezmoi apply` or `chezmoi update`: Modifies the host machine's live `$HOME` filesystem outside the git repository. Always preview with `chezmoi diff` first.
  - Committing or pushing changes to Git (`git commit`, `git push`).
  - Machine-local checks: `tests/cliproxy-environment.zsh` explicitly sources the real workstation `~/.config/zsh/.secret`. Do not run it in unattended or isolated automated regression runs.
  - Modifying secret loading behavior or exposing credentials.

## Non-Obvious Invariants

- **AI CLI wrappers:** Native command options take priority. Wrapper arguments are parsed only in a contiguous prefix before native options. Claude defaults to the `magpie` provider plus `--dangerously-skip-permissions`; explicit provider selection replaces `magpie` and never duplicates the bypass flag. Keep provider environment variables scoped to child execution to avoid parent shell pollution.
- **Provider secrets:** Providers in `private_dot_claude-providers.toml` must reference credentials via `token_var` rather than hardcoding keys. Inline keys are rejected.
- **Bun completions:** Bun's completion hook is managed in `05-compinit.zsh` via `~/.bun/_bun`; do not add redundant sourcing in `dot_zshrc`.
