#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
python3 tools/verify-project.py
mkdir -p .local-output
xcodebuild -jobs 4 -project Veyrandi.xcodeproj -scheme Veyrandi \
    -disableAutomaticPackageResolution -onlyUsePackageVersionsFromResolvedFile \
    -configuration Debug -destination 'generic/platform=iOS Simulator' \
    -derivedDataPath .local-output/DerivedData CODE_SIGNING_ALLOWED=NO \
    build > .local-output/build.log 2>&1 || { tail -80 .local-output/build.log; exit 1; }
echo 'Unsigned Simulator build passed. Log: .local-output/build.log'
