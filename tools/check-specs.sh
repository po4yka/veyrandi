#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
expected_version=$(node -p "require('./package.json').devDependencies['@fission-ai/openspec']")
test "$(./tools/openspec.sh --version)" = "$expected_version" || {
    echo 'Installed OpenSpec differs from package.json. Run npm ci.' >&2
    exit 1
}
# Strict validation; tools/openspec-strict-report.py lets only the requirement-length advice through.
for scope in --all --archived; do
    report="$(./tools/openspec.sh validate "$scope" --strict --json --no-interactive || true)"
    python3 tools/openspec-strict-report.py "$scope" <<<"$report"
done
