#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mode=${1:-all}
case "$#:$mode" in
  0:all|1:portable|1:gate|1:specs|1:host) ;;
  *) echo 'Usage: ./tools/check.sh [portable|gate|specs|host]' >&2; exit 2 ;;
esac
if [ "$mode" = all ] || [ "$mode" = host ]; then
  test "$(xcodegen --version)" = 'Version: 2.49.0' || { echo 'Use XcodeGen 2.49.0.' >&2; exit 1; }
fi
if [ "$mode" != host ]; then
  test "$(node --version)" = 'v26.13.1' || { echo 'Use Node 26.13.1: mise exec -- ./tools/check.sh.' >&2; exit 1; }
fi

# The source checks are independent and write no shared file, so they run at the same time.
logs=.local-output/check
mkdir -p "$logs"
rm -f "$logs"/*.log "$logs"/*.seconds
names=()
pids=()
# An early exit or an interrupt stops each check that still runs, with its children (bash 3.2 has no setsid).
# Each process stops before its children are listed, so no runner starts a child that the list misses.
tree() {
  local child
  kill -STOP "$1" 2> /dev/null || return 0
  echo "$1"
  for child in $(pgrep -P "$1"); do
    tree "$child"
  done
}
stop_checks() {
  local pid process all=()
  # Only running checks: the PID of a finished check can belong to another process now.
  for pid in $(jobs -pr); do
    while read -r process; do all+=("$process"); done < <(tree "$pid")
  done
  # The guard keeps an empty list valid in bash 3.2. A stopped process ends when it continues.
  kill ${all[@]+"${all[@]}"} 2> /dev/null || true
  kill -CONT ${all[@]+"${all[@]}"} 2> /dev/null || true
}
trap stop_checks EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
start() {
  local name="$1"
  shift
  (
    started=$SECONDS
    status=0
    "$@" > "$logs/$name.log" 2>&1 || status=$?
    echo "$((SECONDS - started))" > "$logs/$name.seconds"
    exit "$status"
  ) &
  names+=("$name")
  pids+=("$!")
}
if [ "$mode" != host ]; then
  start specs python3 tools/check-specs.py
  if [ "$mode" = all ]; then
    start gitleaks gitleaks git --no-banner --redact --exit-code 1 --config .gitleaks.toml .
  else
    start gitleaks python3 tools/ci-source.py secrets
  fi
fi
if [ "$mode" = specs ]; then
  start doc-links python3 -m unittest tools.tests.test_repository_rules.RepositoryRuleTests.test_document_links
  start doc-commands python3 -m unittest \
    tools.tests.test_harness_consistency.HarnessConsistencyTests.test_documented_ios_test_commands_pass_the_argument_check
fi
if [ "$mode" = all ] || [ "$mode" = portable ] || [ "$mode" = gate ]; then
  start lfs python3 tools/verify-lfs.py
  start actionlint actionlint
  start zizmor zizmor --offline --no-progress --strict-collection --collect workflows actions dependabot -- .github
  start ruff ruff check --quiet tools
  start shellcheck shellcheck tools/*.sh
  start skills python3 tools/verify-skills.py
  start screen-text python3 tools/screen_text_lint.py --check
  start color-tokens python3 tools/color_tokens.py --check --gate
fi
if [ "$mode" = all ]; then
  start python-tests python3 tools/run-python-tests.py
elif [ "$mode" = gate ]; then
  # Linux only: the Swift checks run in the pinned images of lint.sh. Package.swift keeps only VeyrandiCore there.
  start python-tests python3 tools/run-python-tests.py --portable
  start lint ./tools/lint.sh
  start structure deslop-please --lang swift --allow config/deslop-please.allow
  start core-tests docker run --rm --env TZ=UTC --volume "$PWD:/src" --workdir /src \
    swift:6.4.4@sha256:59c13ac6d7906b5e6ce9a8c2173c561ff8e21b9a0da3273a4953d880b3c89b1e \
    swift test --jobs 4 -Xswiftc -warnings-as-errors
elif [ "$mode" != specs ]; then
  start python-tests python3 tools/run-python-tests.py "--$mode"
fi
if [ "$mode" = all ] || [ "$mode" = host ]; then
  start package-pins python3 tools/ci-source.py package-pins
  start project python3 tools/verify-project.py
  start privacy-manifests plutil -lint App/PrivacyInfo.xcprivacy Widgets/PrivacyInfo.xcprivacy Share/PrivacyInfo.xcprivacy Mac/PrivacyInfo.xcprivacy
  start lint ./tools/lint.sh
  start structure deslop-please --lang swift --allow config/deslop-please.allow
fi
failed=0
for index in "${!pids[@]}"; do
  if ! wait "${pids[$index]}"; then
    failed=1
    printf '%s failed:\n' "${names[$index]}" >&2
    cat "$logs/${names[$index]}.log" >&2 || true
  fi
  name=${names[$index]}
  if [ -f "$logs/$name.seconds" ]; then
    printf '%s: %s seconds\n' "$name" "$(cat "$logs/$name.seconds")"
  fi
done
test "$failed" = 0 || exit 1
case "$mode" in specs|portable|gate) exit 0 ;; esac

# Concurrent cases must not lose increments in shared profile counters.
set -- swift test --force-resolved-versions --jobs 4 --experimental-maximum-parallelization-width 4 --enable-code-coverage \
    -Xswiftc -Xllvm -Xswiftc -instrprof-atomic-counter-update-all -Xswiftc -warnings-as-errors
if [ "$mode" = host ] && [ "${GITHUB_ACTIONS:-}" = true ] && [ "${VEYRANDI_PACKAGE_CACHE_HIT:-}" = true ]; then
  # The exact-key cache holds only this toolchain's package products. Each test run owns its counters.
  rm -rf .build/out/Products/Debug/codecov
  set -- "$@" --skip-build
fi
if [ -n "${VEYRANDI_PACKAGE_EVENTS:-}" ]; then
  TMPDIR="$VEYRANDI_PACKAGE_EVENTS" "$@" --event-stream-version 0 --event-stream-output-path "$VEYRANDI_PACKAGE_EVENTS/merged.jsonl"
else
  "$@"
fi
# SwiftPM in Swift 6.4 exports each test bundle to the same report path, so only the last bundle
# survives (fixed upstream in swiftlang/swift-package-manager 62c2f8d). Export every bundle at once.
report="$(swift test --force-resolved-versions --show-codecov-path)"
codecov="$(dirname "$report")"
objects=()
for bundle in "$(dirname "$codecov")"/*.xctest; do
  objects+=(-object "$bundle/Contents/MacOS/$(basename "$bundle" .xctest)")
done
xcrun llvm-cov export -summary-only -instr-profile="$codecov/default.profdata" "${objects[@]}" > "$codecov/all-tests.json"
mkdir -p .local-output
cp "$codecov/all-tests.json" .local-output/package-coverage.json
python3 tools/verify-coverage.py "$codecov/all-tests.json"
