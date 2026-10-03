#!/bin/bash
# This command creates review candidates. It is not a regression test pass.
set -euo pipefail
cd "$(dirname "$0")/.."
: "${COST_OF_LIFE_SIMULATOR_ID:?Set COST_OF_LIFE_SIMULATOR_ID to a dedicated Simulator UDID.}"
python3 tools/verify-project.py
COST_OF_LIFE_SNAPSHOT_PROFILE="$(python3 tools/snapshot_environment.py "$COST_OF_LIFE_SIMULATOR_ID")"
export COST_OF_LIFE_SNAPSHOT_PROFILE
export COST_OF_LIFE_RECORD_SNAPSHOTS=1
export TZ=UTC
run_id="$(date -u +%Y%m%dT%H%M%SZ)-$$"
mkdir -p .local-output
export SNAPSHOT_ARTIFACTS="$PWD/.local-output/snapshot-diffs-$run_id"
result_path=".local-output/recording-$run_id.xcresult"
status=0
xcodebuild -project CostOfLife.xcodeproj -scheme CostOfLife \
    -configuration Debug -destination "platform=iOS Simulator,id=$COST_OF_LIFE_SIMULATOR_ID" \
    -disableAutomaticPackageResolution -onlyUsePackageVersionsFromResolvedFile \
    -parallel-testing-enabled NO -derivedDataPath .local-output/DerivedData \
    -collect-test-diagnostics never \
    -resultBundlePath "$result_path" CODE_SIGNING_ALLOWED=NO \
    -only-testing:CostOfLifeSnapshotTests \
    test > .local-output/record-snapshots.log 2>&1 || status=$?
if [ "$status" -eq 0 ]; then
    echo "Recording unexpectedly passed. Review the test configuration." >&2
    exit 1
fi
# The five image assertions fail by design; the readability test must pass.
summary_path=".local-output/recording-$run_id.json"
xcrun xcresulttool get test-results summary --path "$result_path" > "$summary_path"
python3 tools/verify_recording.py "$summary_path" "SnapshotTests/Baselines/$COST_OF_LIFE_SNAPSHOT_PROFILE"
echo "Recorded review candidates for $COST_OF_LIFE_SNAPSHOT_PROFILE. Tests failed by design."
echo "Inspect all five PNG files, then run tools/test-ios.sh snapshot in comparison mode."
echo "Recording results: $result_path"
