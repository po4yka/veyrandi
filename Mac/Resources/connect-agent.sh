#!/bin/bash
set +x
set -eu

case "${1:-}" in
    claude) client=(claude mcp add --transport stdio veyrandi) ;;
    codex) client=(codex mcp add veyrandi) ;;
    *) exit 2 ;;
esac

executable="${BASH_SOURCE[0]%/*}/../MacOS/Veyrandi"
IFS= read -r -s -p 'Veyrandi token: ' token
printf '\n' >&2
[[ -n "$token" ]] || exit 1
exec "${client[@]}" --env "VEYRANDI_AGENT_TOKEN=$token" -- "$executable" mcp
