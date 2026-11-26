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
analysis_root="${VEYRANDI_ANALYSIS_OUTPUT_ROOT:-$PWD/.local-output}"
mkdir -p "$analysis_root"
analysis_directory=$(mktemp -d "$analysis_root/static-analysis.XXXXXX")
echo "Static analysis logs: $analysis_directory"
# Select files before the build, so an unknown revision fails at once. The selection
# reads only Git and the work tree; the build writes only to the analysis directory.
python3 tools/analysis_scope.py --output "$analysis_directory/scope" \
    --groups "${VEYRANDI_ANALYSIS_JOBS:-4}" ${scope_arguments[@]+"${scope_arguments[@]}"}
# Fresh data prevents an incremental build from silently omitting compiler inputs.
# The StoreKit tests have their own scheme; both schemes write one compiler log.
: > "$analysis_directory/build.log"
for scheme in Veyrandi VeyrandiStoreKit; do
    xcodebuild -jobs 4 -project Veyrandi.xcodeproj -scheme "$scheme" \
        -configuration Debug -destination 'generic/platform=iOS Simulator' \
        -derivedDataPath "$analysis_directory/DerivedData" \
        -disableAutomaticPackageResolution -onlyUsePackageVersionsFromResolvedFile \
        CODE_SIGNING_ALLOWED=NO ARCHS="$(uname -m)" ONLY_ACTIVE_ARCH=YES \
        build-for-testing >> "$analysis_directory/build.log" 2>&1 || {
            tail -80 "$analysis_directory/build.log"
            exit 1
        }
done
python3 tools/verify-analysis.py "$analysis_directory/build.log"
# Host-only declarations need an actual host SDK and their complete module inputs.
# A fresh SwiftPM scratch directory prevents omitted incremental invocations.
swift build --build-tests --verbose --jobs 4 --force-resolved-versions \
    --scratch-path "$analysis_directory/HostBuild" -Xswiftc -warnings-as-errors \
    > "$analysis_directory/host-build.log" 2>&1 || {
        tail -80 "$analysis_directory/host-build.log"
        exit 1
    }
xcodebuild -jobs 4 -project Veyrandi.xcodeproj -scheme VeyrandiMac \
    -configuration Debug -destination 'generic/platform=macOS' \
    -derivedDataPath "$analysis_directory/DerivedData" \
    -disableAutomaticPackageResolution -onlyUsePackageVersionsFromResolvedFile \
    CODE_SIGNING_ALLOWED=NO ARCHS="$(uname -m)" ONLY_ACTIVE_ARCH=YES \
    build-for-testing >> "$analysis_directory/host-build.log" 2>&1 || {
        tail -80 "$analysis_directory/host-build.log"
        exit 1
    }
python3 tools/analysis_platforms.py "$analysis_directory/scope" \
    "$analysis_directory/build.log" "$analysis_directory/host-build.log"
# Each platform runs at most the selected group width; platforms run sequentially.
analysis_failed=0
tools/run-analysis-groups.sh "$analysis_directory/ios/scope" "$analysis_directory/build.log" || analysis_failed=1
tools/run-analysis-groups.sh "$analysis_directory/host/scope" "$analysis_directory/host-build.log" || analysis_failed=1
verify_arguments=(--expected-files "$analysis_directory/scope/expected.txt")
for log in "$analysis_directory"/{ios,host}/analyze-*.log; do
    if [ -e "$log" ]; then verify_arguments+=(--analyzer-log "$log"); fi
done
python3 tools/verify-analysis.py "$analysis_directory/build.log" "${verify_arguments[@]}"
for log in "$analysis_directory"/{ios,host}/analyze-*.log; do
    if [ -e "$log" ]; then cat "$log"; fi
done
[ "$analysis_failed" -eq 0 ] || exit 1
echo 'Unsigned test build and Swift semantic analysis passed.'
