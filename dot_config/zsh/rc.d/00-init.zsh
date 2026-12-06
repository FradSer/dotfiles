# ==========================================
# Tool Initializations
# ==========================================

typeset -g _BREW_PREFIX="${HOMEBREW_PREFIX:-}"
if [[ -z "$_BREW_PREFIX" ]] && (( $+commands[brew] )); then
  _BREW_PREFIX="$(brew --prefix)"
fi

if [[ -n "$_BREW_PREFIX" && -r "$_BREW_PREFIX/share/evalcache/evalcache.plugin.zsh" ]]; then
  source "$_BREW_PREFIX/share/evalcache/evalcache.plugin.zsh"
fi

# NOTE: evalcache has no cache invalidation. After a `brew upgrade` of a cached
# tool (starship/fzf/zoxide), remove ~/.zsh-evalcache so the next shell caches
# the new version's init output.

# Cache starship init using evalcache
if type starship &>/dev/null; then
  if (( $+functions[_evalcache] )); then
    _evalcache starship init zsh
  else
    eval "$(starship init zsh)"
  fi
fi

# Node.js is provided by mise (shims mode, see ~/.zprofile section 10).
