#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
test "$(xcodegen --version)" = 'Version: 2.46.0' || { echo 'Use XcodeGen 2.46.0.' >&2; exit 1; }
test "$(swiftlint version)" = '0.65.1' || { echo 'Use SwiftLint 0.65.1.' >&2; exit 1; }
./tools/check-specs.sh
python3 -m unittest discover -s tools/tests
python3 tools/verify-project.py
python3 tools/verify-skills.py
plutil -lint App/PrivacyInfo.xcprivacy
swiftlint lint --strict --quiet
xcrun swift-format lint --strict --recursive App Sources Tests UITests E2ETests SnapshotTests Package.swift
swift test
