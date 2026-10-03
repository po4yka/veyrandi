#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
cli='node_modules/@fission-ai/openspec/bin/openspec.js'
if ! test -f "$cli"; then
    echo 'OpenSpec is not installed. Run npm ci --ignore-scripts --no-audit --no-fund.' >&2
    exit 1
fi
# Use the locked project CLI; avoid global tool and telemetry settings.
export OPENSPEC_TELEMETRY=0
export OPENSPEC_NO_UPDATE_CHECK=1
exec node "$cli" "$@"
