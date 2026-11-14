#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
python3 tools/verify-project.py
mkdir -p .local-output
xcodebuild -jobs 4 -project Veyrandi.xcodeproj -scheme Veyrandi \
    -disableAutomaticPackageResolution -onlyUsePackageVersionsFromResolvedFile \
    -configuration Debug -destination 'generic/platform=iOS Simulator' \
    -derivedDataPath .local-output/DerivedData \
    CODE_SIGNING_ALLOWED=YES CODE_SIGN_IDENTITY=- DEVELOPMENT_TEAM= \
    build > .local-output/build.log 2>&1 || { tail -80 .local-output/build.log; exit 1; }
# Ad-hoc signing embeds the entitlements; without iCloud the app stops at launch in CloudKit.
echo 'Ad-hoc signed Simulator build passed. Log: .local-output/build.log'
