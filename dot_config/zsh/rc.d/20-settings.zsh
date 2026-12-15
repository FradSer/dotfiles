# --- Identity & Profile ---
export GITHUB_USERNAME="FradSer"

# GUI editor for interactive shells. .zshenv only sets a terminal editor, which
# scripts and non-interactive shells need because they cannot open a GUI app.
export EDITOR=cot
# cot returns as soon as the document opens, so git needs -w to wait for it.
export GIT_EDITOR="${GIT_EDITOR:-cot -w}"

# History Configuration
HISTFILE=$HOME/.zsh_history
HISTSIZE=100000  # Larger than SAVEHIST so HIST_EXPIRE_DUPS_FIRST has room to work
SAVEHIST=50000

setopt HIST_IGNORE_ALL_DUPS
setopt HIST_FIND_NO_DUPS
setopt HIST_EXPIRE_DUPS_FIRST
setopt HIST_SAVE_NO_DUPS
setopt HIST_IGNORE_SPACE
setopt HIST_REDUCE_BLANKS
setopt HIST_VERIFY
setopt SHARE_HISTORY  # Implies timestamped history file; no EXTENDED_HISTORY needed
setopt AUTO_CD        # Enable auto cd (e.g., ../xxx -> cd ../xxx)
setopt NO_BEEP        # No terminal bell on errors or ambiguous completion
setopt INTERACTIVE_COMMENTS  # Allow # comments on the interactive command line
setopt CD_SILENT      # Do not echo the directory after cd via CDPATH, - or the stack

# --- 1. CDPATH (Search paths for 'cd' or 'autocd') ---
# This allows you to jump to these folders from anywhere without typing the full path
# Not exported: child shells and scripts should not inherit the search path.
# `typeset +x` also clears the flag when it was inherited from an older shell.
typeset +x CDPATH
CDPATH=".:$HOME:$HOME/Developer:$HOME/Downloads:$HOME/Documents"

# --- Modern Tools Theme Settings ---

# 1. Bat (Syntax Highlighting Theme)
# 'base16' provides a clean look that fits many terminal themes
export BAT_THEME="base16"

# 2. LS_COLORS (For eza and fzf-tab)
# Cache dircolors output. Cache is regenerated when missing or when
# $HOME/.dircolors is newer than the cache. Homebrew's coreutils is kept
# unlinked (g-prefixed), so fall back to its gnubin path when the plain
# `dircolors` name is not on PATH.
() {
  local cache="$HOME/.config/zsh/.dircolors.cache"
  local src="$HOME/.dircolors"
  local dircolors_bin="$(command -v dircolors 2>/dev/null || print -r -- /opt/homebrew/opt/coreutils/libexec/gnubin/dircolors)"
  if [[ -x "$dircolors_bin" ]]; then
    if [[ ! -f "$cache" ]] || { [[ -f "$src" ]] && [[ "$src" -nt "$cache" ]] }; then
      if [[ -f "$src" ]]; then
        "$dircolors_bin" -b "$src" > "$cache"
      else
        "$dircolors_bin" -b > "$cache"
      fi
    fi
    source "$cache"
  else
    export LSCOLORS="Gxfxcxdxbxegedabagacad"
  fi
}
