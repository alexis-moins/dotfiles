#!/usr/bin/env bash
# Helper for the claude-history television channel.
# Reads the prompt history of both Claude Code configs:
#   pro   -> ~/.claude        (default config, CLAUDE_CONFIG_DIR unset)
#   perso -> ~/.claude-perso  (CLAUDE_CONFIG_DIR=~/.claude-perso)
#
# One line per session (tab separated), most recent activity first:
#   0 first prompt | 1 project | 2 sessionId | 3 last timestamp(ms) | 4 last date
#   5 project name | 6 config label | 7 number of prompts
#   8 the other prompts, joined (each cut to 300 chars): tv 0.15 only matches on
#     the displayed text, so they go at the end of the display line, off-screen
#     but searchable.
# Slash commands without arguments (/exit, /model, ...) are ignored.
set -euo pipefail

declare -A DIRS=([pro]="$HOME/.claude" [perso]="$HOME/.claude-perso")

hist() { echo "${DIRS[${1// /}]}/history.jsonl"; }

list() { # list [project-filter]
  local filter="${1:-}"
  for label in "${!DIRS[@]}"; do
    local f; f=$(hist "$label")
    [[ -r $f ]] || continue
    jq -s -r --arg l "$label" --arg p "$filter" '
      map(select(($p == "" or .project == $p) and (.display | test("^/\\S*$") | not)))
      | group_by(.sessionId)[]
      | sort_by(.timestamp) as $s
      | ($s | last) as $last
      | [ ($s[0].display | gsub("[\t\r\n]+"; " ")), $last.project, $last.sessionId,
          ($last.timestamp | tostring),
          ($last.timestamp / 1000 | strflocaltime("%Y-%m-%d %H:%M")),
          ($last.project | split("/") | last | .[0:14] | . + " " * (14 - length)),
          ($l + " " * (5 - ($l | length))),
          ($s | length | tostring | " " * (3 - length) + .),
          ($s[1:] | map(.display | gsub("[\t\r\n]+"; " ") | .[0:300]) | join("  ·  ")) ]
      | join("\t")' "$f"
  done | sort -t $'\t' -k4,4nr
}

session() { # session <label> <sessionId> : all prompts of the session, oldest first
  jq -s -c --arg id "$2" \
    'map(select(.sessionId == $id and (.display | test("^/\\S*$") | not))) | sort_by(.timestamp)' \
    "$(hist "$1")"
}

case "${1:-}" in
  list) list ;;
  here) list "$PWD" ;;
  preview) # preview <label> <sessionId>
    session "$2" "$3" | jq -r --arg l "${2// /}" '
      "CONFIG:   \($l)\nPROJECT:  \(last.project)\nSESSION:  \(last.sessionId)\nPROMPTS:  \(length)  (\(first.timestamp / 1000 | strflocaltime("%Y-%m-%d %H:%M")) → \(last.timestamp / 1000 | strflocaltime("%Y-%m-%d %H:%M")))"
      + ([.[] | "\n\n──── \(.timestamp / 1000 | strflocaltime("%Y-%m-%d %H:%M")) ────\n\(.display)"
          + ([.pastedContents[]? | select(.content) | "\n  ── pasted #\(.id) ──\n\(.content)"] | join(""))] | join(""))' ;;
  resume) # resume <label> <project> <sessionId>
    label="${2// /}"
    cd "$3"
    if [[ $label == pro ]]; then unset CLAUDE_CONFIG_DIR; else export CLAUDE_CONFIG_DIR="${DIRS[$label]}"; fi
    exec claude --resume "$4" ;;
  copy) # copy <label> <sessionId> : first prompt of the session
    session "$2" "$3" | jq -j 'first.display' | wl-copy ;;
  *) echo "usage: $0 list|here|preview|resume|copy ..." >&2; exit 1 ;;
esac
