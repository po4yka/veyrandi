#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.." >/dev/null
if [ "$#" -ne 0 ]; then
    echo 'Usage: ./tools/swift-lsp-mcp.sh' >&2
    exit 2
fi
if [ ! -s buildServer.json ] || [ ! -s .compile ]; then
    echo 'Missing iOS index. Run ./tools/prepare-swift-lsp.sh first.' >&2
    exit 1
fi
python3 tools/verify-swift-lsp.py
if [ ! -f node_modules/lsp-mcp-server/dist/index.js ]; then
    echo 'Run npm ci --ignore-scripts --no-audit --no-fund first.' >&2
    exit 1
fi
# A Codex MCP server starts without the mise environment; mise selects the pinned Node.
if command -v mise >/dev/null; then exec mise exec -- node node_modules/lsp-mcp-server/dist/index.js; fi
exec node node_modules/lsp-mcp-server/dist/index.js
