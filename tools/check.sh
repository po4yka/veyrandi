#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
test "$(xcodegen --version)" = 'Version: 2.46.0' || { echo 'Use XcodeGen 2.46.0.' >&2; exit 1; }
./tools/check-specs.sh
actionlint
zizmor --offline --no-progress --strict-collection --collect workflows dependabot -- .github
gitleaks git --no-banner --redact --exit-code 1 --config .gitleaks.toml .
python3 -m unittest discover -s tools/tests
python3 tools/verify-project.py
python3 tools/verify-skills.py
plutil -lint App/PrivacyInfo.xcprivacy
./tools/lint.sh
swift test --enable-code-coverage -Xswiftc -warnings-as-errors
python3 tools/verify-coverage.py "$(swift test --show-codecov-path)"
