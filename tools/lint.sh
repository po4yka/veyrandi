#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
if [ "$#" -ne 0 ]; then
    echo 'Usage: ./tools/lint.sh' >&2
    exit 2
fi
test "$(swiftlint version)" = '0.65.1' || { echo 'Use SwiftLint 0.65.1 from mise.' >&2; exit 1; }
# An explicit --config suppresses nested test configs. Use root discovery.
swiftlint lint --strict --quiet
python3 tools/swift_comments.py check
python3 tools/swift_rules.py check
if [ "$(ulimit -Sn)" != unlimited ] && [ "$(ulimit -Sn)" -lt 4096 ]; then
    ulimit -Sn 4096
fi
xcrun swift-format lint --strict --parallel --recursive App Sources Tests UITests E2ETests SnapshotTests Widgets Share Mac MacUITests Package.swift
