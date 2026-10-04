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
: "${COST_OF_LIFE_SIMULATOR_ID:?Set COST_OF_LIFE_SIMULATOR_ID to a dedicated supported iOS Simulator UDID.}"
python3 tools/verify-project.py
mkdir -p .local-output
selection=(-parallel-testing-enabled NO)
case "$lane" in
    unit) selection+=(-only-testing:CostOfLifeCoreTests -only-testing:CostOfLifeTypographyTests -only-testing:CostOfLifeApplicationTests -only-testing:CostOfLifeIntegrationsTests) ;;
    ui) selection+=(-only-testing:CostOfLifeUITests) ;;
    e2e) selection+=(-only-testing:CostOfLifeE2ETests) ;;
    snapshot) selection+=(-only-testing:CostOfLifeSnapshotTests) ;;
esac
if [ "$lane" = all ] || [ "$lane" = snapshot ]; then
    COST_OF_LIFE_SNAPSHOT_PROFILE="$(python3 tools/snapshot_environment.py "$COST_OF_LIFE_SIMULATOR_ID" --require-baselines)"
    export COST_OF_LIFE_SNAPSHOT_PROFILE
fi
# Normal validation always compares; recording has a separate explicit command.
export COST_OF_LIFE_RECORD_SNAPSHOTS=0
export TZ=UTC
# Xcode requires a new result path for each run. Preserve previous results.
run_id="$(date -u +%Y%m%dT%H%M%SZ)-$$"
result_path=".local-output/tests-$lane-$run_id.xcresult"
export SNAPSHOT_ARTIFACTS="$PWD/.local-output/snapshot-diffs-$run_id"
xcodebuild -project CostOfLife.xcodeproj -scheme CostOfLife \
    -configuration Debug -destination "platform=iOS Simulator,id=$COST_OF_LIFE_SIMULATOR_ID" \
    -disableAutomaticPackageResolution -onlyUsePackageVersionsFromResolvedFile \
    -derivedDataPath .local-output/DerivedData \
    -resultBundlePath "$result_path" CODE_SIGNING_ALLOWED=NO \
    "${selection[@]}" \
    test > .local-output/test-ios.log 2>&1 || { tail -100 .local-output/test-ios.log; exit 1; }
echo "iOS $lane tests passed. Results: $result_path"
