# Claude Code provider wrapper. Management uses Python 3.11+ (tomllib).
export GOOGLE_VERTEX_LOCATION="us-central1"
export CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS=1
export CLAUDE_CODE_NEW_INIT=1
export CLAUDE_CODE_NO_FLICKER=1
export CLAUDE_CODE_SIMPLE_SYSTEM_PROMPT=1
export CLAUDE_CODE_FORK_SUBAGENT=1
export CLAUDE_AUTO_BACKGROUND_TASKS=1

CLAUDE_PROVIDERS_FILE="${HOME}/.config/zsh/.claude-providers.toml"
CLAUDE_PROVIDER_TOOL="${CLAUDE_PROVIDER_TOOL:-${HOME}/.config/zsh/claude-provider.py}"
typeset -gA _CLAUDE_PROVIDERS
typeset -ga _CLAUDE_PROVIDER_NAMES

_claude_providers_load() {
  local records name field value
  _CLAUDE_PROVIDERS=()
  _CLAUDE_PROVIDER_NAMES=()
  records="$(python3 "$CLAUDE_PROVIDER_TOOL" load "$CLAUDE_PROVIDERS_FILE")" || return
  while IFS= read -r -d '' name && IFS= read -r -d '' field && IFS= read -r -d '' value; do
    _CLAUDE_PROVIDERS[${name}::${field}]="$value"
    (( ${_CLAUDE_PROVIDER_NAMES[(Ie)$name]} )) || _CLAUDE_PROVIDER_NAMES+=("$name")
  done < <(printf '%s' "$records")
  return 0
}

_claude_provider_get() { print -r -- "${_CLAUDE_PROVIDERS[${1}::${2}]-}" }

# Provider names for completion functions, loaded in a subshell so the
# caller's cache is untouched.
_claude_provider_names() { _claude_providers_load && print -rl -- "${_CLAUDE_PROVIDER_NAMES[@]}" }

# Resolve --NAME shorthand against the provider file. claude() runs in a
# subshell, so reloading the cache here cannot mutate the caller's globals.
_claude_provider_is_name() {
  local name="${1#--}"
  [[ "$name" != provider && "$name" != yolo ]] || return 1
  [[ -f "$CLAUDE_PROVIDER_TOOL" ]] || return 1
  [[ "$name" =~ ^[A-Za-z0-9_-]+$ ]] || return 1
  _claude_providers_load 2>/dev/null || return 1
  (( ${_CLAUDE_PROVIDER_NAMES[(Ie)$name]} ))
}

claude() (
  trap '[[ ! -t 1 ]] || printf "\e[>0u"' EXIT
  local -a args=("$@")
  # The helper consumes a leading prefix of --yolo,
  # --dangerously-skip-permissions and --provider NAME on its own. Only the
  # --NAME shorthand is resolved here: as the first argument, or right after a
  # leading bypass flag.
  local -i index=1
  [[ "${args[index]-}" == (--yolo|--dangerously-skip-permissions) ]] && (( index++ ))
  if [[ "${args[index]-}" == --?* ]] && _claude_provider_is_name "${args[index]}"; then
    args=("${(@)args[1,index-1]}" --provider "${args[index]#--}" "${(@)args[index+1,-1]}")
  fi
  # Native-first calls fall back to the real claude when the helper is missing;
  # a leading wrapper option always needs the helper.
  if [[ -f "$CLAUDE_PROVIDER_TOOL" || "${args[1]-}" == (--yolo|--dangerously-skip-permissions|--provider) ]]; then
    command python3 "$CLAUDE_PROVIDER_TOOL" run "$CLAUDE_PROVIDERS_FILE" "${args[@]}"
  else
    command claude "${args[@]}"
  fi
)

claude-provider() {
  local action="${1:-list}"
  (( $# )) && shift
  python3 "$CLAUDE_PROVIDER_TOOL" "$action" "$CLAUDE_PROVIDERS_FILE" "$@"
}

alias cpf='claude-provider'
