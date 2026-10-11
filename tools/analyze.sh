#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
usage='Usage: ./tools/analyze.sh [--changed-since REVISION]'
scope_arguments=()
if [ "$#" -eq 2 ] && [ "$1" = '--changed-since' ] && [ -n "$2" ]; then
    scope_arguments=(--changed-since "$2")
elif [ "$#" -ne 0 ]; then
    echo "$usage" >&2
    exit 2
fi
test "$(swiftlint version)" = '0.65.1' || { echo 'Use SwiftLint 0.65.1 from mise.' >&2; exit 1; }
python3 tools/verify-project.py
mkdir -p .local-output
analysis_directory=$(mktemp -d "$PWD/.local-output/static-analysis.XXXXXX")
echo "Static analysis logs: $analysis_directory"
# Select files before the build, so an unknown revision fails at once. The selection
# reads only Git and the work tree; the build writes only to the analysis directory.
python3 tools/analysis_scope.py --output "$analysis_directory/scope" \
    --groups "${VEYRANDI_ANALYSIS_JOBS:-4}" ${scope_arguments[@]+"${scope_arguments[@]}"}
# Fresh data prevents an incremental build from silently omitting compiler inputs.
xcodebuild -jobs 4 -project Veyrandi.xcodeproj -scheme Veyrandi \
    -configuration Debug -destination 'generic/platform=iOS Simulator' \
    -derivedDataPath "$analysis_directory/DerivedData" \
    -disableAutomaticPackageResolution -onlyUsePackageVersionsFromResolvedFile \
    CODE_SIGNING_ALLOWED=NO ARCHS="$(uname -m)" ONLY_ACTIVE_ARCH=YES \
    build-for-testing > "$analysis_directory/build.log" 2>&1 || {
        tail -80 "$analysis_directory/build.log"
        exit 1
    }
python3 tools/verify-analysis.py "$analysis_directory/build.log"
# The analyzer checks one file at a time, so groups of files run in parallel.
tools/run-analysis-groups.sh "$analysis_directory/scope" "$analysis_directory/build.log"
verify_arguments=(--expected-files "$analysis_directory/scope/expected.txt")
for log in "$analysis_directory"/analyze-*.log; do
    if [ -e "$log" ]; then verify_arguments+=(--analyzer-log "$log"); fi
done
python3 tools/verify-analysis.py "$analysis_directory/build.log" "${verify_arguments[@]}"
for log in "$analysis_directory"/analyze-*.log; do
    if [ -e "$log" ]; then cat "$log"; fi
done
echo 'Unsigned test build and Swift semantic analysis passed.'
