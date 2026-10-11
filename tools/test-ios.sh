#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
lane="${1:-all}"
case "$lane" in
    all|unit|ui|e2e|snapshot) ;;
    *) echo "Unknown test lane: $lane. Use all, unit, ui, e2e, or snapshot." >&2; exit 2 ;;
esac
if [ "$#" -gt 1 ]; then
    echo "Usage: tools/test-ios.sh [all|unit|ui|e2e|snapshot]" >&2
    exit 2
fi
: "${VEYRANDI_SIMULATOR_ID:?Set VEYRANDI_SIMULATOR_ID to a dedicated supported iOS Simulator UDID.}"
python3 tools/verify-project.py
mkdir -p .local-output
selection=(-parallel-testing-enabled NO)
case "$lane" in
    unit) selection+=(-only-testing:VeyrandiCoreTests -only-testing:VeyrandiMotionTests -only-testing:VeyrandiTypographyTests -only-testing:VeyrandiCardTests -only-testing:VeyrandiShellTests -only-testing:VeyrandiApplicationTests -only-testing:VeyrandiIntegrationsTests) ;;
    ui) selection+=(-only-testing:VeyrandiUITests) ;;
    e2e) selection+=(-only-testing:VeyrandiE2ETests) ;;
    snapshot) selection+=(-only-testing:VeyrandiSnapshotTests) ;;
esac
if [ "$lane" = all ] || [ "$lane" = snapshot ]; then
    VEYRANDI_SNAPSHOT_PROFILE="$(python3 tools/snapshot_environment.py "$VEYRANDI_SIMULATOR_ID" --require-baselines)"
    export VEYRANDI_SNAPSHOT_PROFILE
fi
# Normal validation always compares; recording has a separate explicit command.
export VEYRANDI_RECORD_SNAPSHOTS=0
export TZ=UTC
# CI passes the fresh analysis build directory, so the test action builds only out-of-date tasks.
derived_data="${VEYRANDI_DERIVED_DATA:-.local-output/DerivedData}"
# Xcode requires a new result path for each run. Preserve previous results.
run_id="$(date -u +%Y%m%dT%H%M%SZ)-$$"
result_path=".local-output/tests-$lane-$run_id.xcresult"
export SNAPSHOT_ARTIFACTS="$PWD/.local-output/snapshot-diffs-$run_id"
xcodebuild -project Veyrandi.xcodeproj -scheme Veyrandi \
    -configuration Debug -destination "platform=iOS Simulator,id=$VEYRANDI_SIMULATOR_ID" \
    -disableAutomaticPackageResolution -onlyUsePackageVersionsFromResolvedFile \
    -derivedDataPath "$derived_data" \
    -resultBundlePath "$result_path" CODE_SIGNING_ALLOWED=NO \
    "${selection[@]}" \
    test > .local-output/test-ios.log 2>&1 || { tail -100 .local-output/test-ios.log; exit 1; }
echo "iOS $lane tests passed. Results: $result_path"
