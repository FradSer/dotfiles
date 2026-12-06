# ==========================================
# Aliases
# ==========================================

# --- 1. System & Productivity ---
unalias reload esecret 2>/dev/null || true
reload() {
  if [[ -o login ]]; then
    exec zsh -l
  else
    exec zsh
  fi
}
esecret() {
  local -a editor=("${(@Q)${(z)${EDITOR:-vi}}}")
  "${editor[@]}" "$HOME/.config/zsh/.secret"
}
alias p="pnpm"
alias brewst='brew bundle --file="$HOME/.local/share/chezmoi/Brewfile"'
alias ..="cd .."
alias ...="cd ../.."
alias ....="cd ../../.."
alias grep="grep --color=auto"
alias ip="ipconfig getifaddr en0" # macOS Quick IP

# Quick Jump
alias down='cd "$HOME/Downloads"'
alias dev='cd "$HOME/Developer"'
alias doc='cd "$HOME/Documents"'

if type bat &>/dev/null; then
  # bat only when the output is a terminal: piped or captured calls get the
  # real cat, which also accepts the options bat rejects (cat -v, cat -A, ...).
  cat() {
    if [[ -t 1 ]]; then
      command bat "$@"
    else
      command /bin/cat "$@"
    fi
  }
fi

# --- 2. File System (Enhanced ls) ---
# Use eza (modern ls replacement) if available, otherwise fallback to ls
if type eza &>/dev/null; then
  # eza >= 0.23 reads piped stdin as a file list, so without a path it prints
  # nothing in scripts and agent shells. A terminal needs no help; otherwise
  # "." is added when the arguments hold no path (options that take a value
  # are listed so their values are not mistaken for one).
  _eza() {
    [[ -t 0 ]] && { command eza "$@"; return }
    local -a args=("$@")
    local -a valued=(-L --level -w --width -I --ignore-glob -s --sort -t --time --time-style --color-scale-mode --color-scale --color --icons --hyperlink -F --classify --absolute)
    local i
    for (( i = 1; i <= $#args; i++ )); do
      if (( ${valued[(I)$args[i]]} )); then
        (( i++ ))
      elif [[ $args[i] != -* ]]; then
        command eza "$@"
        return
      fi
    done
    command eza "$@" .
  }
  ls()   { _eza --icons --git --group-directories-first "$@" }
  ll()   { _eza -l --icons --git -a --group-directories-first "$@" }
  l()    { _eza -l --icons --git --group-directories-first "$@" }
  la()   { _eza -la --icons --git --group-directories-first "$@" }
  # `--icons` takes an optional value, so it must not sit right before a path.
  tree() { _eza --tree --icons=auto "$@" }
else
  alias ll="ls -lah"
  alias la="ls -A"
  alias l="ls -CF"
fi

# Safety nets (prevent accidental deletions)
# alias rm="rm -i"
# alias cp="cp -i"
# alias mv="mv -i"

# --- 3. Git (The "Essential" OMZ set) ---
# Selected essential Git aliases from Oh-My-Zsh

alias g="git"

# Status & Diff
alias gst="git status"
alias gd="git diff"
alias gds="git diff --staged"

# Branching
alias gco="git checkout"
alias gcb="git checkout -b"
alias gb="git branch"
alias gbd="git branch -d"
alias gm="git merge"

# Add & Commit
alias ga="git add"
alias gaa="git add --all"
alias gc="git commit -v"
alias gcmsg="git commit -m"
alias gcam="git commit -a -m" # Add all tracked & commit
alias gamend="git commit --amend"

# Pull & Push
alias gl="git pull"
alias gp="git push"
alias gpsup='git push --set-upstream origin $(git branch --show-current)'
alias gpf="git push --force-with-lease" # Safer than --force

# Log
alias glog="git log --oneline --decorate --graph"
alias glol="git log --graph --pretty='%Cred%h%Creset -%C(auto)%d%Creset %s %Cgreen(%cr) %C(bold blue)<%an>%Creset'"

# Stash
alias gsta="git stash push"
alias gstp="git stash pop"
alias gstl="git stash list"

# --- 4. Global Aliases (Pipeline shortcuts) ---
alias -g H='| head'
alias -g T='| tail'
alias -g G='| grep'
alias -g L='| less'
alias -g NUL='> /dev/null 2>&1'
