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
  case "${1-}" in
    --dangerously-skip-permissions)
      if [[ "${2-}" == --?* ]] && _claude_provider_is_name "$2"; then
        local name="${2#--}"
        shift 2
        command python3 "$CLAUDE_PROVIDER_TOOL" run "$CLAUDE_PROVIDERS_FILE" \
          --provider "$name" "$@"
      else
        command python3 "$CLAUDE_PROVIDER_TOOL" run "$CLAUDE_PROVIDERS_FILE" "$@"
      fi
      ;;
    --yolo)
      if [[ "${2-}" == --?* ]] && _claude_provider_is_name "$2"; then
        local name="${2#--}"
        shift 2
        command python3 "$CLAUDE_PROVIDER_TOOL" run "$CLAUDE_PROVIDERS_FILE" \
          --provider "$name" "$@"
      else
        command python3 "$CLAUDE_PROVIDER_TOOL" run "$CLAUDE_PROVIDERS_FILE" "$@"
      fi
      ;;
    --provider) command python3 "$CLAUDE_PROVIDER_TOOL" run "$CLAUDE_PROVIDERS_FILE" "$@" ;;
    --?*)
      if [[ -f "$CLAUDE_PROVIDER_TOOL" ]]; then
        local name="${1#--}"
        if _claude_provider_is_name "$1"; then
          shift
          command python3 "$CLAUDE_PROVIDER_TOOL" run "$CLAUDE_PROVIDERS_FILE" \
            --provider "$name" "$@"
        else
          command python3 "$CLAUDE_PROVIDER_TOOL" run "$CLAUDE_PROVIDERS_FILE" "$@"
        fi
      else
        command claude "$@"
      fi
      ;;
    *)
      if [[ -f "$CLAUDE_PROVIDER_TOOL" ]]; then
        command python3 "$CLAUDE_PROVIDER_TOOL" run "$CLAUDE_PROVIDERS_FILE" "$@"
      else
        command claude "$@"
      fi
      ;;
  esac
)

claude-provider() {
  local action="${1:-list}"
  (( $# )) && shift
  python3 "$CLAUDE_PROVIDER_TOOL" "$action" "$CLAUDE_PROVIDERS_FILE" "$@"
}

alias cpf='claude-provider'
