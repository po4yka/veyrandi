#!/bin/bash
# Runs the real StoreKit 2 calls against Tests/VeyrandiStoreKitTests/VeyrandiLocal.storekit in a test hosted by the app.
# Needs no App Store account, signing team or network. Not part of test-ios.sh or CI.
set -euo pipefail
cd "$(dirname "$0")/.."
: "${VEYRANDI_SIMULATOR_ID:?Set VEYRANDI_SIMULATOR_ID to a dedicated supported iOS Simulator UDID.}"
python3 tools/verify-project.py
output_root="${VEYRANDI_TEST_OUTPUT_ROOT:-$PWD/.local-output}"
mkdir -p "$output_root"
stamp="$(date -u +%Y%m%dT%H%M%SZ)-$$"
xcodebuild -jobs 4 -project Veyrandi.xcodeproj -scheme VeyrandiStoreKit -configuration Debug \
    -destination "platform=iOS Simulator,id=$VEYRANDI_SIMULATOR_ID" -parallel-testing-enabled NO \
    -derivedDataPath "${VEYRANDI_DERIVED_DATA:-.local-output/DerivedData}" \
    -resultBundlePath "$output_root/storekit-$stamp.xcresult" \
    CODE_SIGNING_ALLOWED=YES CODE_SIGN_IDENTITY=- DEVELOPMENT_TEAM= \
    test >"$output_root/storekit-$stamp.log" 2>&1 || { echo "StoreKit tests failed: $output_root/storekit-$stamp.log" >&2; exit 1; }
# The exit code of xcodebuild is zero also when no test ran. The result summary must show tests, all passed.
summary_path="$output_root/storekit-$stamp-summary.json"
xcrun xcresulttool get test-results summary --path "$output_root/storekit-$stamp.xcresult" > "$summary_path"
python3 tools/verify-test-results.py unit "$summary_path"
echo "StoreKit tests passed: $output_root/storekit-$stamp.log"
