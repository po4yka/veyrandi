#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
: "${COST_OF_LIVE_SIMULATOR_ID:?Set COST_OF_LIVE_SIMULATOR_ID to a dedicated iOS 26 Simulator UDID.}"
python3 tools/verify-project.py
mkdir -p .local-output
# Xcode requires a new result path for each run. Preserve previous results.
result_path=".local-output/tests-$(date -u +%Y%m%dT%H%M%SZ)-$$.xcresult"
xcodebuild -project CostOfLive.xcodeproj -scheme CostOfLive \
    -configuration Debug -destination "platform=iOS Simulator,id=$COST_OF_LIVE_SIMULATOR_ID" \
    -parallel-testing-enabled NO -derivedDataPath .local-output/DerivedData \
    -resultBundlePath "$result_path" CODE_SIGNING_ALLOWED=NO \
    test > .local-output/test-ios.log 2>&1 || { tail -100 .local-output/test-ios.log; exit 1; }
echo "All iOS tests passed. Results: $result_path"
