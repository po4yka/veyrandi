#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
# Package.swift keeps only VeyrandiCore and its tests on Linux.
docker run --rm --env TZ=UTC --volume "$PWD:/src" --workdir /src \
    swift:6.4.4@sha256:59c13ac6d7906b5e6ce9a8c2173c561ff8e21b9a0da3273a4953d880b3c89b1e \
    swift test --jobs 4 -Xswiftc -warnings-as-errors
