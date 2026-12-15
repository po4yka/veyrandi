#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
usage='Usage: ./tools/analyze.sh [--changed-since REVISION] [--platform ios|host [--shard INDEX/COUNT]]'
scope_arguments=()
platforms=(ios host)
platform_arguments=()
platform=''
part=''
while [ "$#" -gt 0 ]; do
    if [ "$#" -ge 2 ] && [ "$1" = '--changed-since' ] && [ -n "$2" ] && [ "${#scope_arguments[@]}" -eq 0 ]; then
        scope_arguments=(--changed-since "$2")
    elif [ "$#" -ge 2 ] && [ "$1" = '--platform' ] && [[ "$2" == ios || "$2" == host ]] && [ -z "$platform" ]; then
        platform=$2
    # One hosted job cannot analyze every iOS file in its time limit, so a job takes one part.
    elif [ "$#" -ge 2 ] && [ "$1" = '--shard' ] && [[ "$2" =~ ^[1-9][0-9]?/[1-9][0-9]?$ ]] \
        && (( ${2%/*} <= ${2#*/} && ${2#*/} <= 16 )) && [ -z "$part" ]; then
        part=$2
    else
        echo "$usage" >&2
        exit 2
    fi
    shift 2
done
if [ -n "$part" ] && [ -z "$platform" ]; then
    echo "$usage" >&2
    exit 2
fi
if [ -n "$platform" ]; then
    platforms=("$platform")
    platform_arguments=(--platform "$platform")
    [ -z "$part" ] || platform_arguments+=(--shard "$part")
fi
test "$(swiftlint version)" = '0.65.1' || { echo 'Use SwiftLint 0.65.1 from mise.' >&2; exit 1; }
if [ "${VEYRANDI_SHARED_PROJECT_CHECK:-}" != 1 ]; then
    python3 tools/verify-project.py
fi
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
if [[ " ${platforms[*]} " == *" ios "* ]]; then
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
    echo "iOS compiler evidence ready at ${SECONDS}s"
fi
if [[ " ${platforms[*]} " == *" host "* ]]; then
    swift build --build-tests --verbose --jobs 4 --force-resolved-versions \
        --scratch-path "$analysis_directory/HostBuild" -Xswiftc -warnings-as-errors \
        > "$analysis_directory/host-build.log" 2> "$analysis_directory/host-build.stderr" || {
            tail -n 80 "$analysis_directory/host-build.log" "$analysis_directory/host-build.stderr"
            exit 1
        }
    # Asset diagnostics can interrupt a Swift driver line when both streams share a descriptor.
    printf '\n' >> "$analysis_directory/host-build.log"
    cat "$analysis_directory/host-build.stderr" >> "$analysis_directory/host-build.log"
    xcodebuild -jobs 4 -project Veyrandi.xcodeproj -scheme VeyrandiMac \
        -configuration Debug -destination 'generic/platform=macOS' \
        -derivedDataPath "$analysis_directory/DerivedData" \
        -disableAutomaticPackageResolution -onlyUsePackageVersionsFromResolvedFile \
        CODE_SIGNING_ALLOWED=NO ARCHS="$(uname -m)" ONLY_ACTIVE_ARCH=YES \
        build-for-testing >> "$analysis_directory/host-build.log" 2>&1 || {
            tail -80 "$analysis_directory/host-build.log"
            exit 1
        }
    echo "Mac compiler evidence ready at ${SECONDS}s"
fi
python3 tools/analysis_platforms.py "$analysis_directory/scope" \
    "$analysis_directory/build.log" "$analysis_directory/host-build.log" ${platform_arguments[@]+"${platform_arguments[@]}"}
analysis_failed=0
for platform in "${platforms[@]}"; do
    compiler_log="$analysis_directory/build.log"
    verify_arguments=()
    if [ "$platform" = host ]; then
        compiler_log="$analysis_directory/host-build.log"
        verify_arguments+=(--host)
    fi
    scope="$analysis_directory/$platform/scope"
    tools/run-analysis-groups.sh "$scope" "$compiler_log" || analysis_failed=1
    verify_arguments+=(--expected-files "$scope/expected.txt")
    for log in "$analysis_directory/$platform"/analyze-*.log; do
        if [ -e "$log" ]; then
            verify_arguments+=(--analyzer-log "$log")
            cat "$log"
        fi
    done
    python3 tools/verify-analysis.py "$compiler_log" "${verify_arguments[@]}" || analysis_failed=1
    echo "$platform semantic analysis finished at ${SECONDS}s"
done
[ "$analysis_failed" -eq 0 ] || exit 1
echo 'Unsigned test build and Swift semantic analysis passed.'
