#!/bin/zsh
# Sync T3 Code's portable settings through this repository.
#
#   t3-settings.zsh export   copy the live settings into t3/
#   t3-settings.zsh import   merge t3/ into the live settings on this machine
#
# T3 Code owns ~/.t3/userdata/settings.json and rewrites it at runtime, so
# chezmoi never manages it. Import merges the snapshot into the live file:
# snapshot keys win, keys that exist only on this machine (environmentName,
# anything a newer T3 Code added) stay. Close T3 Code before importing.
#
# T3_USERDATA and T3_SNAPSHOT override the live and snapshot directories.

set -euo pipefail

repo=${0:A:h:h}
live=${T3_USERDATA:-$HOME/.t3/userdata}
snapshot=${T3_SNAPSHOT:-$repo/t3}

# Inline credentials never reach the repository: a non-empty value under a
# credential key that is not already a placeholder becomes one. Keybinding
# entries also use a "key" field, so only unambiguous names are matched.
redact() {
  jq 'walk(if type == "object" then with_entries(
        if (.key | test("^(apiKey|managementKey|accessToken|refreshToken|authToken|token|secret|pass(word|phrase)?|credential)$"; "i"))
           and (.value | type == "string")
        then (if (.value | test("^[*•]*$")) then . else .value = "******" end)
        else . end)
      else . end)'
}

export_snapshot() {
  local file
  mkdir -p "$snapshot"
  for file in settings.json client-settings.json keybindings.json; do
    [[ -f "$live/$file" ]] || { print -u2 "t3-settings: missing $live/$file"; exit 1 }
    if [[ $file == settings.json ]]; then
      jq --indent 2 'del(.environmentName)' "$live/$file" | redact > "$snapshot/$file"
    else
      jq --indent 2 '.' "$live/$file" | redact > "$snapshot/$file"
    fi
  done
  print "t3-settings: exported settings.json client-settings.json keybindings.json to $snapshot"
}

import_snapshot() {
  local file content
  for file in settings.json client-settings.json keybindings.json; do
    [[ -f "$snapshot/$file" ]] || { print -u2 "t3-settings: missing $snapshot/$file"; exit 1 }
    [[ -f "$live/$file" ]] || { print -u2 "t3-settings: missing $live/$file (start T3 Code once first)"; exit 1 }
    if [[ $file == keybindings.json ]]; then
      content=$(jq --indent 2 '.' "$snapshot/$file")
    else
      content=$(jq --slurpfile snap "$snapshot/$file" --indent 2 '. * $snap[0]' "$live/$file")
    fi
    print -r -- "$content" > "$live/$file"
  done
  print "t3-settings: imported settings.json client-settings.json keybindings.json into $live"
}

case ${1:-} in
  export) export_snapshot ;;
  import) import_snapshot ;;
  *) print -u2 "usage: t3-settings.zsh export|import"; exit 2 ;;
esac
