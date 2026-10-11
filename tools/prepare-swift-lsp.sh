#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.." >/dev/null
if [ "$#" -ne 0 ]; then
    echo 'Usage: ./tools/prepare-swift-lsp.sh' >&2
    exit 2
fi
python3 tools/verify-project.py
python3 tools/install-xcode-build-server.py
index_directory="$PWD/.local-output/swift-lsp"
server_path="$index_directory/xcode-build-server/xcode-build-server"
# Preserve a build-server configuration owned by another workflow.
if [ -e buildServer.json ]; then
    python3 - "$server_path" <<'PY'
import json, sys
from pathlib import Path
configuration = json.loads(Path("buildServer.json").read_text())
if configuration.get("argv") != [sys.argv[1]]:
    raise SystemExit("Existing buildServer.json belongs to another workflow; inspect it first.")
PY
fi
# A clean build records compiler settings for every app and test target.
build_directory=$(mktemp -d "$index_directory/build.XXXXXX")
echo "Swift LSP build logs: $build_directory"
xcodebuild -jobs 4 -project Veyrandi.xcodeproj -scheme Veyrandi \
    -configuration Debug -destination 'generic/platform=iOS Simulator' \
    -derivedDataPath "$build_directory/DerivedData" \
    -disableAutomaticPackageResolution -onlyUsePackageVersionsFromResolvedFile \
    CODE_SIGNING_ALLOWED=NO ARCHS="$(uname -m)" ONLY_ACTIVE_ARCH=YES \
    COMPILER_INDEX_STORE_ENABLE=YES build-for-testing > "$build_directory/build.log" 2>&1 || {
        tail -80 "$build_directory/build.log"
        exit 1
    }
python3 tools/verify-analysis.py "$build_directory/build.log"
"$server_path" parse "$build_directory/build.log"
python3 - "$build_directory" <<'PY'
import json, subprocess, sys
from pathlib import Path
state = {
    "root": str(Path.cwd()),
    "developerDirectory": subprocess.check_output(["xcode-select", "-p"], text=True).strip(),
    "buildDirectory": sys.argv[1],
}
Path(".local-output/swift-lsp/index.json").write_text(json.dumps(state, indent=2) + "\n")
PY
python3 tools/verify-swift-lsp.py
echo 'iOS index prepared. Restart agent sessions to load their tools.'
