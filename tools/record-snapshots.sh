#!/bin/bash
# This command creates review candidates. It is not a regression test pass.
set -euo pipefail
cd "$(dirname "$0")/.."
# A shell without mise activation does not load the [env] of .mise.local.toml.
if [ -z "${VEYRANDI_SIMULATOR_ID:-}" ] && command -v mise > /dev/null; then
    VEYRANDI_SIMULATOR_ID="$(mise env --json 2> /dev/null \
        | python3 -c 'import json, sys; print(json.load(sys.stdin).get("VEYRANDI_SIMULATOR_ID", ""))' 2> /dev/null || true)"
fi
: "${VEYRANDI_SIMULATOR_ID:?Set VEYRANDI_SIMULATOR_ID to a dedicated Simulator UDID, in the shell or in .mise.local.toml (docs/testing.md#run-tests).}"
python3 tools/verify-project.py
VEYRANDI_SNAPSHOT_PROFILE="$(python3 tools/snapshot_environment.py "$VEYRANDI_SIMULATOR_ID")"
export VEYRANDI_SNAPSHOT_PROFILE
export VEYRANDI_RECORD_SNAPSHOTS=1
export TZ=UTC
run_id="$(date -u +%Y%m%dT%H%M%SZ)-$$"
mkdir -p .local-output
export SNAPSHOT_ARTIFACTS="$PWD/.local-output/snapshot-diffs-$run_id"
result_path=".local-output/recording-$run_id.xcresult"
status=0
xcodebuild -jobs 4 -project Veyrandi.xcodeproj -scheme Veyrandi \
    -configuration Debug -destination "platform=iOS Simulator,id=$VEYRANDI_SIMULATOR_ID" \
    -disableAutomaticPackageResolution -onlyUsePackageVersionsFromResolvedFile \
    -parallel-testing-enabled NO -derivedDataPath .local-output/DerivedData \
    -collect-test-diagnostics never \
    -resultBundlePath "$result_path" CODE_SIGNING_ALLOWED=NO \
    -only-testing:VeyrandiSnapshotTests \
    test > .local-output/record-snapshots.log 2>&1 || status=$?
if [ "$status" -eq 0 ]; then
    echo "Recording unexpectedly passed. Review the test configuration." >&2
    exit 1
fi
# Every image assertion fails by design; the readability test must pass.
summary_path=".local-output/recording-$run_id.json"
xcrun xcresulttool get test-results summary --path "$result_path" > "$summary_path"
python3 tools/verify_recording.py "$summary_path" "SnapshotTests/Baselines/$VEYRANDI_SNAPSHOT_PROFILE"
echo "Recorded review candidates for $VEYRANDI_SNAPSHOT_PROFILE. Tests failed by design."
echo "Inspect every PNG file, then run tools/test-ios.sh snapshot with the recorded VeyrandiSnapshotTests classes in comparison mode."
echo "Recording results: $result_path"
