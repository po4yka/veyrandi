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
uuid_pattern='^[0-9A-Fa-f]{8}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{12}$'
[[ "$grant" =~ $uuid_pattern ]] || exit 1
if [[ "$1" == claude ]] && details="$(claude mcp get veyrandi 2>/dev/null)"; then
    previous=
    user_scope=false
    same_host=false
    while IFS= read -r line; do
        case "$line" in
            "  Scope: User config"*) user_scope=true ;;
            "  Command: $executable") same_host=true ;;
            "  Args: mcp --grant "*) previous="${line#*--grant }" ;;
            "  Environment"*) exit 1 ;;
        esac
    done <<< "$details"
    unset details
    if [[ "$user_scope" == true ]]; then
        if [[ "$same_host" != true || ! "$previous" =~ $uuid_pattern ]]; then
            echo 'The existing Claude Code registration was not changed. Check it in Claude Code.' >&2
            exit 1
        fi
        [[ "$previous" != "$grant" ]] || exit 0
        claude mcp remove --scope user veyrandi >/dev/null
        trap '
            "${client[@]}" -- "$executable" mcp --grant "$previous" >/dev/null 2>&1 ||
                echo "Could not restore the previous registration. Reconnect Veyrandi in Claude Code." >&2
        ' EXIT
        "${client[@]}" -- "$executable" mcp --grant "$grant"
        trap - EXIT
        exit 0
    fi
fi
exec "${client[@]}" -- "$executable" mcp --grant "$grant"
