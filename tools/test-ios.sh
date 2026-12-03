#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
usage="Usage: tools/test-ios.sh <unit|ui|large-text|e2e|snapshot> Target/Class[/method] ...
       tools/test-ios.sh --full <all|unit|ui|large-text|ipad|e2e|snapshot>"
full=0
arguments=()
for argument in "$@"; do
    if [ "$argument" = --full ]; then full=1; else arguments+=("$argument"); fi
done
set -- ${arguments[@]+"${arguments[@]}"}
lane="${1:-}"
case "$lane" in
    all|unit|ui|large-text|ipad|e2e|snapshot) ;;
    "") echo "$usage" >&2; exit 2 ;;
    *) echo "Unknown test lane: $lane. Use all, unit, ui, large-text, ipad, e2e, or snapshot." >&2; exit 2 ;;
esac
shift
# Target/Class[/method] filters select a targeted run; --full runs the complete lane on request.
filters=("$@")
if [ "$full" = 1 ] && [ "${#filters[@]}" -gt 0 ]; then
    echo "--full runs the complete lane and takes no test filters." >&2
    exit 2
fi
if [ "$full" = 0 ] && [ "${#filters[@]}" -eq 0 ]; then
    echo "$usage" >&2
    echo "Run the test classes that cover the change. A complete lane needs --full: the owner asks for it, or release validation needs it." >&2
    exit 2
fi
case "$lane" in
    unit) targets=" VeyrandiCoreTests VeyrandiMotionTests VeyrandiTypographyTests VeyrandiCardTests VeyrandiShellTests VeyrandiApplicationTests VeyrandiIntegrationsTests VeyrandiPersistenceTests VeyrandiAppTests VeyrandiWidgetTests " ;;
    ui|large-text) targets=" VeyrandiUITests " ;;
    e2e) targets=" VeyrandiE2ETests " ;;
    snapshot) targets=" VeyrandiSnapshotTests " ;;
    *) targets="" ;;
esac
for filter in ${filters[@]+"${filters[@]}"}; do
    # Swift Testing names end with "()" and can sit in nested suites.
    if [[ ! "$filter" =~ ^[A-Za-z][A-Za-z0-9_]*(/[A-Za-z_][A-Za-z0-9_]*(\(\))?){1,3}$ ]] \
        || [[ "$targets" != *" ${filter%%/*} "* ]]; then
        echo "$usage" >&2
        echo "Test filters need the unit, ui, large-text, e2e, or snapshot lane and a Target/Class of that lane; ipad and all keep their exact inventory." >&2
        exit 2
    fi
done
# A shell without mise activation does not load the [env] of .mise.local.toml.
if [ -z "${VEYRANDI_SIMULATOR_ID:-}" ] && command -v mise > /dev/null; then
    VEYRANDI_SIMULATOR_ID="$(mise env --json 2> /dev/null \
        | python3 -c 'import json, sys; print(json.load(sys.stdin).get("VEYRANDI_SIMULATOR_ID", ""))' 2> /dev/null || true)"
fi
: "${VEYRANDI_SIMULATOR_ID:?Set VEYRANDI_SIMULATOR_ID to a dedicated supported iOS Simulator UDID, in the shell or in .mise.local.toml (docs/testing.md#run-tests).}"
if [ "$lane" = ipad ]; then
    python3 - "$VEYRANDI_SIMULATOR_ID" <<'PY'
import json
import subprocess
import sys

inventory = json.loads(subprocess.check_output(
    ["xcrun", "simctl", "list", "devices", "available", "--json"], text=True,
))
device = next((
    device for devices in inventory["devices"].values() for device in devices
    if device["udid"] == sys.argv[1]
), None)
if device is None or not device.get("isAvailable") or ".iPad-" not in device.get("deviceTypeIdentifier", ""):
    raise SystemExit("The ipad lane requires a dedicated iPad Simulator.")
PY
fi
python3 tools/verify-project.py
output_root="${VEYRANDI_TEST_OUTPUT_ROOT:-$PWD/.local-output}"
mkdir -p "$output_root"
output_root="$(cd "$output_root" && pwd)"
if [ ! -w "$output_root" ]; then
    echo "The native test artifact root is not writable: $output_root" >&2
    exit 1
fi
selection=(-parallel-testing-enabled NO)
case "$lane" in
    unit) selection+=(-only-testing:VeyrandiCoreTests -only-testing:VeyrandiMotionTests -only-testing:VeyrandiTypographyTests -only-testing:VeyrandiCardTests -only-testing:VeyrandiShellTests -only-testing:VeyrandiApplicationTests -only-testing:VeyrandiIntegrationsTests -only-testing:VeyrandiPersistenceTests -only-testing:VeyrandiAppTests -only-testing:VeyrandiWidgetTests) ;;
    ui|large-text)
        # The large-text lane owns the UI tests at the largest text size; the ui lane runs all other UI tests.
        large_text_cases="$(python3 tools/verify-test-results.py large-text-cases)"
        if [ -z "$large_text_cases" ]; then
            echo "The large-text lane must select its test methods." >&2
            exit 1
        fi
        if [ "$lane" = ui ]; then selection+=(-only-testing:VeyrandiUITests); option=-skip-testing; else option=-only-testing; fi
        while IFS= read -r case_name; do selection+=("$option:VeyrandiUITests/$case_name"); done <<< "$large_text_cases"
        ;;
    ipad)
        # Assignment preserves generator failures; process substitution would hide them.
        ipad_selectors="$(python3 tools/verify-test-results.py ipad-selectors)"
        if [ -z "$ipad_selectors" ]; then
            echo "The ipad registry must select its explicit test methods." >&2
            exit 1
        fi
        while IFS= read -r selector; do
            case "$selector" in
                -only-testing:VeyrandiUITests/*/test*) selection+=("$selector") ;;
                *) echo "Invalid explicit ipad test selector: $selector" >&2; exit 1 ;;
            esac
        done <<< "$ipad_selectors"
        ;;
    e2e) selection+=(-only-testing:VeyrandiE2ETests) ;;
    snapshot) selection+=(-only-testing:VeyrandiSnapshotTests) ;;
esac
if [ "${#filters[@]}" -gt 0 ]; then
    selection=(-parallel-testing-enabled NO)
    for filter in "${filters[@]}"; do selection+=("-only-testing:$filter"); done
fi
# The complete local ui and large-text lanes run their test classes on four clones of the dedicated Simulator.
# A filtered run and every other lane use one device; CI does not use this script and keeps one worker.
default_workers=1
if { [ "$lane" = ui ] || [ "$lane" = large-text ]; } && [ "${#filters[@]}" -eq 0 ]; then default_workers=4; fi
workers="${VEYRANDI_TEST_WORKERS:-$default_workers}"
case "$workers" in
    [1-8]) ;;
    *) echo "VEYRANDI_TEST_WORKERS must be a number from 1 to 8." >&2; exit 1 ;;
esac
if [ "$workers" -gt 1 ]; then
    if [ "$lane" != ui ] && [ "$lane" != large-text ]; then
        echo "VEYRANDI_TEST_WORKERS applies only to the ui and large-text lanes." >&2
        exit 1
    fi
    selection[1]=YES
    selection+=(-parallel-testing-worker-count "$workers")
fi
if [ "$lane" = all ] || [ "$lane" = snapshot ]; then
    VEYRANDI_SNAPSHOT_PROFILE="$(python3 tools/snapshot_environment.py "$VEYRANDI_SIMULATOR_ID" --require-baselines)"
    export VEYRANDI_SNAPSHOT_PROFILE
fi
# The file and photo capture tests open synthetic files and a receipt with the system pickers.
if [ "$lane" = all ] || [ "$lane" = ui ] || [ "$lane" = large-text ]; then
    python3 tools/stage-ui-fixtures.py "$VEYRANDI_SIMULATOR_ID"
fi
# Normal validation always compares; recording has a separate explicit command.
export VEYRANDI_RECORD_SNAPSHOTS=0
# The hosted snapshot tolerance is for CI only; a local run compares exactly.
export VEYRANDI_HOSTED_RENDERER=0
export TZ=UTC
# CI passes the fresh analysis build directory, so the test action builds only out-of-date tasks.
derived_data="${VEYRANDI_DERIVED_DATA:-.local-output/DerivedData}"
# Xcode requires a new result path for each run. Preserve previous results.
run_id="$(date -u +%Y%m%dT%H%M%SZ)-$$"
result_path="$output_root/tests-$lane-$run_id.xcresult"
log_path="$output_root/tests-$lane-$run_id.log"
export SNAPSHOT_ARTIFACTS="$output_root/snapshot-diffs-$run_id"
exec 3> "$log_path"
test_status=0
echo "iOS $lane command log: $log_path"
xcodebuild -jobs 4 -project Veyrandi.xcodeproj -scheme Veyrandi \
    -configuration Debug -destination "platform=iOS Simulator,id=$VEYRANDI_SIMULATOR_ID" \
    -disableAutomaticPackageResolution -onlyUsePackageVersionsFromResolvedFile \
    -derivedDataPath "$derived_data" \
    -resultBundlePath "$result_path" CODE_SIGNING_ALLOWED=YES CODE_SIGN_IDENTITY=- DEVELOPMENT_TEAM= \
    "${selection[@]}" \
    test >&3 2>&1 || test_status=$?
exec 3>&-
# Preserve the native result even when a later SDK export cannot read the bundle.
printf '%s\n' "$test_status" > "${result_path%.xcresult}-native-exit.txt"
if [ "$test_status" -ne 0 ]; then tail -100 "$log_path"; fi
summary_path="${result_path%.xcresult}-summary.json"
xcrun xcresulttool get test-results summary --path "$result_path" > "$summary_path"
verification=("$lane" "$summary_path")
if [ "$lane" = ipad ]; then
    tests_path="${result_path%.xcresult}-tests.json"
    xcrun xcresulttool get test-results tests --path "$result_path" > "$tests_path"
    verification+=("$tests_path")
fi
python3 tools/verify-test-results.py "${verification[@]}"
if [ "$test_status" -ne 0 ]; then exit 1; fi
echo "iOS $lane tests passed. Results: $result_path"
