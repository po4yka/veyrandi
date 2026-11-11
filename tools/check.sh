#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
test "$(xcodegen --version)" = 'Version: 2.46.0' || { echo 'Use XcodeGen 2.46.0.' >&2; exit 1; }
test "$(node --version)" = 'v26.13.0' || { echo 'Use Node 26.13.0: mise exec -- ./tools/check.sh.' >&2; exit 1; }
python3 tools/verify-artwork-lfs.py
python3 tools/verify-native-icons.py --index
./tools/check-specs.sh
actionlint
zizmor --offline --no-progress --strict-collection --collect workflows actions dependabot -- .github
gitleaks git --no-banner --redact --exit-code 1 --config .gitleaks.toml .
python3 tools/mockup_browser.py verify
python3 tools/run-python-tests.py
python3 tools/verify-project.py
python3 tools/verify-skills.py
# Screen text: no app copy explains the layout (EN) or reads as generated copy (EN and RU) (DESIGN.md section 1).
python3 tools/screen_text_lint.py --check
# Visual tells: no gradient, glow, endless loop, or new off-scale spacing in the app layer (taste review).
python3 tools/visual_tell_gate.py --check
# Color tokens: every generated copy equals docs/design/color-tokens.json, and the values and rendered tokens meet the floors.
python3 tools/color_tokens.py --check --gate
# Motion tokens and the DTCG export: every generated copy equals its source.
python3 tools/motion_tokens.py --check
python3 tools/design_tokens_export.py --check
for page in docs/design/index.html docs/design/mockups/{root-screens,upcoming-calendar,widgets,card-use-cases,difference-card}.html; do
  if ! matrix_output="$(python3 .agents/skills/ios-html-mockup/scripts/token-matrix.py "$page" --gate --fail-only)"; then
    printf '%s\n' "$matrix_output" >&2
    exit 1
  fi
done
plutil -lint App/PrivacyInfo.xcprivacy Widgets/PrivacyInfo.xcprivacy Share/PrivacyInfo.xcprivacy
./tools/lint.sh
# Concurrent cases must not lose increments in shared profile counters.
swift test --jobs 4 --experimental-maximum-parallelization-width 4 --enable-code-coverage \
    -Xswiftc -Xllvm -Xswiftc -instrprof-atomic-counter-update-all -Xswiftc -warnings-as-errors
# SwiftPM in Swift 6.4 exports each test bundle to the same report path, so only the last bundle
# survives (fixed upstream in swiftlang/swift-package-manager 62c2f8d). Export every bundle at once.
report="$(swift test --show-codecov-path)"
codecov="$(dirname "$report")"
objects=()
for bundle in "$(dirname "$codecov")"/*.xctest; do
  objects+=(-object "$bundle/Contents/MacOS/$(basename "$bundle" .xctest)")
done
xcrun llvm-cov export -summary-only -instr-profile="$codecov/default.profdata" "${objects[@]}" > "$codecov/all-tests.json"
mkdir -p .local-output
cp "$codecov/all-tests.json" .local-output/package-coverage.json
python3 tools/verify-coverage.py "$codecov/all-tests.json"
