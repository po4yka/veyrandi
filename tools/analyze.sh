#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
if [ "$#" -ne 0 ]; then
    echo 'Usage: ./tools/analyze.sh' >&2
    exit 2
fi
test "$(swiftlint version)" = '0.65.1' || { echo 'Use SwiftLint 0.65.1 from mise.' >&2; exit 1; }
python3 tools/verify-project.py
mkdir -p .local-output
analysis_directory=$(mktemp -d "$PWD/.local-output/static-analysis.XXXXXX")
echo "Static analysis logs: $analysis_directory"
# Fresh data prevents an incremental build from silently omitting compiler inputs.
xcodebuild -project CostOfLife.xcodeproj -scheme CostOfLife \
    -configuration Debug -destination 'generic/platform=iOS Simulator' \
    -derivedDataPath "$analysis_directory/DerivedData" \
    -disableAutomaticPackageResolution -onlyUsePackageVersionsFromResolvedFile \
    CODE_SIGNING_ALLOWED=NO ARCHS="$(uname -m)" ONLY_ACTIVE_ARCH=YES \
    build-for-testing > "$analysis_directory/build.log" 2>&1 || {
        tail -80 "$analysis_directory/build.log"
        exit 1
    }
python3 tools/verify-analysis.py "$analysis_directory/build.log"
# Root discovery retains the nested configs for every test layer.
swiftlint analyze --strict --compiler-log-path "$analysis_directory/build.log" \
    > "$analysis_directory/analyze.log" 2>&1 || {
        cat "$analysis_directory/analyze.log"
        exit 1
    }
python3 tools/verify-analysis.py "$analysis_directory/build.log" \
    --analyzer-log "$analysis_directory/analyze.log"
cat "$analysis_directory/analyze.log"
echo 'Unsigned test build and Swift semantic analysis passed.'
