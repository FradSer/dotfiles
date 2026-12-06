#!/bin/bash

# Claude Code Status Line
# Reads JSON input from stdin and displays contextual information

input=$(cat)

# Parse all fields in a single jq call. Use unit separator (0x1f) as delimiter:
# a plain tab is whitespace for bash read, so two consecutive empty fields would
# collapse and shift every later field. 0x1f never appears in these values.
IFS=$'\x1f' read -r model_name model_id current_dir project_dir output_style cc_version <<< "$(
  echo "$input" | jq -r '[
    (.model.display_name // "Claude"),
    (.model.id // ""),
    (.workspace.current_dir // ""),
    (.workspace.project_dir // ""),
    (.output_style.name // ""),
    (.version // "unknown")
  ] | join("")'
)"

# Detect OpenCode-backed sessions (e.g. "opencode/deepseek-v4-flash[1m]")
is_opencode=false
case "$model_id $model_name" in
  *opencode*) is_opencode=true ;;
esac

# Get current provider name from URL
PROVIDER="${ANTHROPIC_BASE_URL:-}"
if [[ -n "$PROVIDER" ]]; then
  DOMAIN=$(echo "$PROVIDER" | sed 's|https://||;s|/.*||;s|^www\.||')
  PROVIDER_NAME=$(echo "$DOMAIN" | awk -F. '{print (NF>=2) ? $(NF-1) : $1}')
else
  PROVIDER_NAME="unknown"
fi

# Build display directory (handled by the dir plugin — handles git worktrees,
# showing the main repo + /.../ + worktree name so the project is identifiable)
display_dir="$("$HOME/.claude/statusline.d/dir.sh" <<< "$input" 2>/dev/null)"
[[ -z "$display_dir" ]] && display_dir="$(basename "$current_dir")"

# Get all git info using a single git status call
git_info=""
if git -C "$current_dir" rev-parse --git-dir >/dev/null 2>&1; then
  branch=$(git -C "$current_dir" branch --show-current 2>/dev/null)

  # Detect rebase/merge/cherry-pick state
  git_dir=$(git -C "$current_dir" rev-parse --absolute-git-dir 2>/dev/null)
  rebase_suffix=""
  if [[ -d "$git_dir/rebase-merge" ]]; then
    rebase_cur=$(cat "$git_dir/rebase-merge/msgnum" 2>/dev/null)
    rebase_tot=$(cat "$git_dir/rebase-merge/end" 2>/dev/null)
    short_hash=$(git -C "$current_dir" rev-parse --short=7 HEAD 2>/dev/null)
    branch="HEAD ($short_hash)"
    rebase_suffix=" (REBASING $rebase_cur/$rebase_tot)"
  elif [[ -d "$git_dir/rebase-apply" ]]; then
    rebase_cur=$(cat "$git_dir/rebase-apply/next" 2>/dev/null)
    rebase_tot=$(cat "$git_dir/rebase-apply/last" 2>/dev/null)
    short_hash=$(git -C "$current_dir" rev-parse --short=7 HEAD 2>/dev/null)
    branch="HEAD ($short_hash)"
    rebase_suffix=" (REBASING $rebase_cur/$rebase_tot)"
  elif [[ -f "$git_dir/MERGE_HEAD" ]]; then
    rebase_suffix=" (MERGING)"
  elif [[ -f "$git_dir/CHERRY_PICK_HEAD" ]]; then
    rebase_suffix=" (CHERRY-PICKING)"
  fi
  [[ -z "$branch" ]] && branch="HEAD"

  git_flags=""
  git_status_output=$(git -C "$current_dir" status --porcelain 2>/dev/null)
  # Order mirrors starship git_status defaults: conflicted stashed deleted renamed modified staged untracked, then ahead_behind
  conflict_re='^(DD|AU|UD|UA|DU|AA|UU)'
  echo "$git_status_output" | grep -qE "$conflict_re" && git_flags="${git_flags}="  # conflicted
  git -C "$current_dir" rev-parse --verify refs/stash >/dev/null 2>&1 && git_flags="${git_flags}\$"  # stashed
  tracked=$(echo "$git_status_output" | grep -vE "$conflict_re")
  echo "$tracked" | grep -qE "^(D.|.D)" && git_flags="${git_flags}✘"  # deleted (index or worktree)
  echo "$tracked" | grep -qE "^(R.|.R)" && git_flags="${git_flags}»"  # renamed (index or worktree)
  echo "$tracked" | grep -qE "^.[MT]" && git_flags="${git_flags}!"  # modified/typechange (worktree)
  echo "$tracked" | grep -qE "^[MAT]" && git_flags="${git_flags}+"  # staged (index add/modify/typechange)
  echo "$git_status_output" | grep -q "^??" && git_flags="${git_flags}?"  # untracked
  ahead_behind=$(git -C "$current_dir" rev-list --left-right --count @{upstream}...HEAD 2>/dev/null)
  if [[ -n "$ahead_behind" ]]; then
    behind=$(echo "$ahead_behind" | awk '{print $1}')
    ahead=$(echo "$ahead_behind" | awk '{print $2}')
    if [[ "$ahead" -gt 0 && "$behind" -gt 0 ]]; then
      git_flags="${git_flags}⇕"  # diverged
    elif [[ "$ahead" -gt 0 ]]; then
      git_flags="${git_flags}⇡"
    elif [[ "$behind" -gt 0 ]]; then
      git_flags="${git_flags}⇣"
    fi
  fi
  [[ -n "$git_flags" ]] && git_flags=" [$git_flags]"

  git_info=" on   $branch$rebase_suffix$git_flags"
fi

# Usage countdown/color helpers (shared by Claude and OpenCode usage)
# Convert resets_at timestamp to human-readable countdown label
_countdown_label() {
  local resets_at=$1 fallback=$2
  if [[ -z "$resets_at" || "$resets_at" == "-" ]]; then
    echo "$fallback"
    return
  fi
  local ts="$resets_at"
  ts="${ts%Z}"
  ts="${ts%%+*}"
  ts="${ts%%.*}"
  local resets_epoch
  resets_epoch=$(TZ=UTC date -j -f "%Y-%m-%dT%H:%M:%S" "$ts" "+%s" 2>/dev/null)
  if [[ -z "$resets_epoch" ]]; then
    echo "$fallback"
    return
  fi
  _countdown_secs "$(( resets_epoch - $(date +%s) ))"
}

# Single largest unit, round-half-up, promoting on overflow so boundary
# artifacts like 60m / 24h never surface (e.g. 59m30s -> 1h, 6d12h -> 7d).
_countdown_secs() {
  local secs_left=$1
  if [[ $secs_left -le 60 ]]; then
    echo "now"
  else
    local mins=$(( (secs_left + 30) / 60 ))
    local hrs=$(( (secs_left + 1800) / 3600 ))
    if   [[ $mins -lt 60 ]]; then echo "${mins}m"
    elif [[ $hrs  -lt 24 ]]; then echo "${hrs}h"
    else                          echo "$(( (secs_left + 43200) / 86400 ))d"
    fi
  fi
}

# Color based on remaining: red < 10%, yellow 10-30%, gray >= 30%
_usage_color() {
  local rem=$1
  if   [[ $rem -lt 10 ]]; then printf '\033[31m'  # red
  elif [[ $rem -lt 30 ]]; then printf '\033[33m'  # yellow
  else                         printf '\033[90m'  # gray
  fi
}

# Output style indicator
style_indicator=""
[[ "$output_style" != "default" && -n "$output_style" ]] && style_indicator=" [$output_style]"

# Usage quota — only for official Claude API (skip if using external provider)
usage_str=""
if [[ -z "${ANTHROPIC_BASE_URL:-}" ]]; then
  USAGE_CACHE="/tmp/claude-statusline-usage.json"
  USAGE_LOCK="/tmp/claude-statusline-usage.lock"
  CACHE_MAX_AGE=300  # 5 minutes

  # Check if cache is fresh
  _cache_fresh=false
  if [[ -f "$USAGE_CACHE" ]]; then
    cache_age=$(( $(date +%s) - $(stat -f %m "$USAGE_CACHE" 2>/dev/null || echo 0) ))
    [[ $cache_age -lt $CACHE_MAX_AGE ]] && _cache_fresh=true
  fi

  # Fetch usage only if cache is stale and not locked
  if [[ "$_cache_fresh" == "false" ]]; then
    # Check lock to prevent concurrent requests
    _lock_stale=true
    if [[ -f "$USAGE_LOCK" ]]; then
      lock_age=$(( $(date +%s) - $(stat -f %m "$USAGE_LOCK" 2>/dev/null || echo 0) ))
      [[ $lock_age -lt 30 ]] && _lock_stale=false
    fi

    if [[ "$_lock_stale" == "true" ]]; then
      # Create lock file
      touch "$USAGE_LOCK"

      blob=$(security find-generic-password -s "Claude Code-credentials" -w 2>/dev/null)
      token=$(echo "$blob" | jq -r '.claudeAiOauth.accessToken // empty' 2>/dev/null)

      if [[ -n "$token" ]]; then
        http_code=$(curl -s --max-time 5 -w "%{http_code}" -o "$USAGE_CACHE.tmp" \
          -H "Authorization: Bearer $token" \
          -H "anthropic-beta: oauth-2025-04-20" \
          -H "User-Agent: claude-code/$cc_version" \
          "https://api.anthropic.com/api/oauth/usage" 2>/dev/null)

        # Only update cache if request succeeded (200) or partially failed (429 = keep old cache)
        if [[ "$http_code" == "200" ]]; then
          mv "$USAGE_CACHE.tmp" "$USAGE_CACHE"
        else
          rm -f "$USAGE_CACHE.tmp"
        fi
      fi
    fi
  fi

  # Parse cached data (display latest available, never show placeholder)
  usage_parts=""
  if [[ -f "$USAGE_CACHE" ]]; then
    IFS=$'\t' read -r five_used seven_used five_resets_at seven_resets_at <<< "$(
      jq -r '[
        (.five_hour.utilization  // -1 | floor | tostring),
        (.seven_day.utilization  // -1 | floor | tostring),
        (.five_hour.resets_at    // "-"),
        (.seven_day.resets_at    // "-")
      ] | @tsv' "$USAGE_CACHE" 2>/dev/null
    )"

    if [[ "$five_used" -ge 0 ]] 2>/dev/null; then
      five_rem=$(( 100 - five_used ))
      c=$(_usage_color "$five_rem")
      five_label=$(_countdown_label "$five_resets_at" "5h")
      usage_parts+="\033[90m${five_label} \033[0m${c}${five_rem}%\033[0m"
    fi

    if [[ "$seven_used" -ge 0 ]] 2>/dev/null; then
      [[ -n "$usage_parts" ]] && usage_parts+="\033[90m · \033[0m"
      seven_rem=$(( 100 - seven_used ))
      c=$(_usage_color "$seven_rem")
      seven_label=$(_countdown_label "$seven_resets_at" "7d")
      usage_parts+="\033[90m${seven_label} \033[0m${c}${seven_rem}%\033[0m"
    fi
  fi

  [[ -n "$usage_parts" ]] && usage_str="\033[90m · \033[0m${usage_parts}"
fi

# OpenCode Go subscription usage — when the session runs an opencode model.
# Handled by the dedicated plugin script (reads Chrome cookies via CodexBarCLI,
# falls back to a local opencode DB estimate). Output includes the leading
# " · " separator when usage is available.
if [[ "$is_opencode" == "true" ]]; then
  _oc_plugin_out="$("$HOME/.claude/statusline.d/opencode.sh" <<< "$input" 2>/dev/null)"
  [[ -n "$_oc_plugin_out" ]] && usage_str="$_oc_plugin_out"
fi

printf "\033[36m%s\033[0m\033[90m in %s\033[0m\033[32m%s\033[0m\033[34m%s\033[0m%b" \
  "$model_name" \
  "$display_dir" \
  "$git_info" \
  "$style_indicator" \
  "$usage_str"
