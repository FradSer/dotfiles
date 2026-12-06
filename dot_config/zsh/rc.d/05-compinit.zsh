# ==========================================
# Zsh Completion System
# ==========================================
# FPATH must be extended BEFORE compinit runs, otherwise completions
# from $HOME/.config/zsh/completions and brew's zsh-completions never load.

typeset -U fpath

if [[ -n "$_BREW_PREFIX" ]]; then
  fpath=("$_BREW_PREFIX/share/zsh-completions" "$_BREW_PREFIX/share/zsh/site-functions" $fpath)
fi
fpath=("$HOME/.config/zsh/completions" "$HOME/.config/zsh/functions" $fpath)

# The dump lives in the XDG cache. A dump younger than a day is reused with
# -C (skips the rebuild and the security checks); an older or missing dump
# gets a full compinit. The glob qualifier needs EXTENDED_GLOB, so this runs
# in a function with its own options.
() {
  emulate -L zsh
  setopt extended_glob
  local _zcd="${XDG_CACHE_HOME:-$HOME/.cache}/zsh/zcompdump-${ZSH_VERSION}"
  [[ -d "${_zcd:h}" ]] || mkdir -p -- "${_zcd:h}"
  autoload -Uz compinit
  if [[ -n "$_zcd"(#qN.m-1) ]]; then
    compinit -i -C -d "$_zcd"
  else
    compinit -i -d "$_zcd"
  fi
}

# Bun's generated completion registers itself with compdef.
if [[ -r "$HOME/.bun/_bun" && -s "$HOME/.bun/_bun" ]]; then
  source "$HOME/.bun/_bun"
fi

# --- Completion Behavior ---
setopt auto_menu         # Show completion menu on successive Tab press
setopt complete_in_word  # Complete from within a word
setopt always_to_end     # Move cursor to end after completion

# Completion caching
zstyle ':completion:*' use-cache yes
zstyle ':completion:*' cache-path "$HOME/.cache/zsh/completions"

# Case-insensitive + hyphen-insensitive matching
zstyle ':completion:*' matcher-list 'm:{[:lower:][:upper:]}={[:upper:][:lower:]}' 'r:|[._-]=* r:|=*' 'l:|=* r:|=*'

# Special directories (. and ..)
zstyle ':completion:*' special-dirs true

# cd completion: current directory first, then CDPATH dirs
zstyle ':completion:*:cd:*' tag-order 'local-directories' 'path-directories' 'directory-stack' 'named-directories'

# SSH hosts: zsh 5.9's _ssh_hosts reads ~/.ssh/config (aliases, Include files)
# but not known_hosts. A `hosts` style would make it return before the config
# is read, so known_hosts entries are added on top of its result instead.
if autoload -Uz +X _ssh_hosts 2>/dev/null; then
  functions[_ssh_hosts_config]=$functions[_ssh_hosts]
  _ssh_hosts() {
    local -a known_hosts
    local h
    if [[ -r "$HOME/.ssh/known_hosts" ]]; then
      for h in ${${(f)"$(<$HOME/.ssh/known_hosts)"}%% *}; do
        [[ $h == \[*\]:* ]] && h=${${h#\[}%%\]*}
        known_hosts+=(${(s:,:)h})
      done
      known_hosts=(${(u)known_hosts:#\|*})
    fi
    local ret=1
    _ssh_hosts_config "$@" && ret=0
    if (( $#known_hosts )); then
      _wanted hosts expl 'known host' compadd "$@" -a known_hosts && ret=0
    fi
    return ret
  }
fi
