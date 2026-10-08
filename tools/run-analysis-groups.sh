#!/bin/bash
# Run the semantic analyzer for each group file of a scope directory in parallel.
# Usage: tools/run-analysis-groups.sh SCOPE_DIRECTORY COMPILER_LOG
# Each group writes analyze-<n>.log next to the scope directory. All groups finish
# before the result, so the output names every failed group.
set -euo pipefail
(( $# == 2 )) || { echo 'Usage: tools/run-analysis-groups.sh SCOPE_DIRECTORY COMPILER_LOG' >&2; exit 2; }
scope=$1
compiler_log=$2
swiftlint=${VEYRANDI_SWIFTLINT:-swiftlint}
logs=()
processes=()
# $! is the xargs process of each pipeline; the analyzer runs as its child.
stop_groups() {
    for process in ${processes[@]+"${processes[@]}"}; do
        pkill -TERM -P "$process" 2>/dev/null || true
        kill "$process" 2>/dev/null || true
    done
}
trap 'stop_groups; exit 130' INT
trap 'stop_groups; exit 143' TERM
for group in "$scope"/group-*.txt; do
    [ -e "$group" ] || continue
    index=$(basename "$group" .txt)
    log="$(dirname "$scope")/analyze-${index#group-}.log"
    # Root discovery retains the nested configs for every test layer.
    tr '\n' '\0' < "$group" | xargs -0 "$swiftlint" analyze --strict \
        --compiler-log-path "$compiler_log" > "$log" 2>&1 &
    logs+=("$log")
    processes+=("$!")
done
failed=()
for index in ${processes[@]+"${!processes[@]}"}; do
    wait "${processes[$index]}" || failed+=("${logs[$index]}")
done
processes=()
for log in ${failed[@]+"${failed[@]}"}; do
    echo "Semantic analysis failed in $(basename "$log"):"
    cat "$log"
done
(( ${#failed[@]} == 0 ))
