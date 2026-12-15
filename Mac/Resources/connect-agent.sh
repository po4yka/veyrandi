#!/bin/bash
set +x
set -eu

case "${1:-}" in
    claude) client=(claude mcp add --scope user --transport stdio veyrandi) ;;
    codex) client=(codex mcp add veyrandi) ;;
    *) exit 2 ;;
esac

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
executable="$(cd -- "$script_dir/../MacOS" && pwd -P)/Veyrandi"
IFS= read -r -s -p 'Veyrandi token: ' token
printf '\n' >&2
[[ -n "$token" ]] || exit 1
grant="$(printf '%s' "$token" | "$executable" register-agent)"
unset token
[[ "$grant" =~ ^[0-9A-Fa-f]{8}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{12}$ ]] || exit 1
[[ "$1" != claude ]] || claude mcp remove --scope user veyrandi >/dev/null 2>&1 || true
exec "${client[@]}" -- "$executable" mcp --grant "$grant"
