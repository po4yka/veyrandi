#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
expected_version=$(node -p "require('./package.json').devDependencies['@fission-ai/openspec']")
test "$(./tools/openspec.sh --version)" = "$expected_version" || {
    echo 'Installed OpenSpec differs from package.json. Run npm ci.' >&2
    exit 1
}
./tools/openspec.sh validate --all --strict --no-interactive
./tools/openspec.sh validate --archived --strict --no-interactive
