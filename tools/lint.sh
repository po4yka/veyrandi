#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
if [ "$#" -ne 0 ]; then
    echo 'Usage: ./tools/lint.sh' >&2
    exit 2
fi
swift_format=(xcrun swift-format)
if [ "$(uname)" = Linux ]; then
    # The pinned images have the versions of .mise.toml and of the selected Xcode.
    swiftlint() {
        docker run --rm --volume "$PWD:/src:ro" --workdir /src --entrypoint swiftlint \
            ghcr.io/realm/swiftlint:0.65.1@sha256:f47e083201e47a136cda5ae847595bfe00226c444ca226fa74fa5dc648a9b057 "$@"
    }
    swift_format=(docker run --rm --volume "$PWD:/src:ro" --workdir /src
        swift:6.4.4@sha256:59c13ac6d7906b5e6ce9a8c2173c561ff8e21b9a0da3273a4953d880b3c89b1e swift format)
fi
test "$(swiftlint version)" = '0.65.1' || { echo 'Use SwiftLint 0.65.1 from mise.' >&2; exit 1; }
# An explicit --config suppresses nested test configs. Use root discovery.
swiftlint lint --strict --quiet
python3 tools/swift_comments.py check
python3 tools/swift_rules.py check
if [ "$(ulimit -Sn)" != unlimited ] && [ "$(ulimit -Sn)" -lt 4096 ]; then
    ulimit -Sn 4096
fi
"${swift_format[@]}" lint --strict --parallel --recursive App Sources Tests UITests E2ETests SnapshotTests Widgets Share Mac MacUITests Package.swift
