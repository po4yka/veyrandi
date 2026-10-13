#!/bin/bash
# Make native glass chrome screenshots in a throwaway Simulator for comparison with the HTML mockups.
# Variants: light, dark, contrast-light, and contrast-dark (Increase Contrast). Output: .local-output/native-chrome-probe/<time>/.
set -euo pipefail
cd "$(dirname "$0")/.."
if [ "$#" -gt 2 ]; then
    echo 'Usage: tools/native-chrome-probe.sh [device-type-identifier] [runtime-identifier]' >&2
    exit 2
fi
command -v xcodegen >/dev/null || { echo 'Install XcodeGen (mise) first.' >&2; exit 1; }
device_type="${1:-com.apple.CoreSimulator.SimDeviceType.iPhone-18-Pro-Max}"
runtime="${2:-com.apple.CoreSimulator.SimRuntime.iOS-27-0}"
out="$PWD/.local-output/native-chrome-probe/$(date +%Y%m%d-%H%M%S)"
work="$(mktemp -d "${TMPDIR:-/tmp}/native-chrome-probe.XXXXXX")"
udid=''
cleanup() {
    if [ -n "$udid" ]; then
        xcrun simctl shutdown "$udid" >/dev/null 2>&1 || true
        xcrun simctl delete "$udid" >/dev/null 2>&1 || true
    fi
    rm -rf "$work"
    rmdir "$out" 2>/dev/null || true # an empty output folder means no screenshot was made
}
trap cleanup EXIT
mkdir -p "$out"
cp -R tools/native-chrome-probe/. "$work/"
(cd "$work" && xcodegen generate --quiet)
udid="$(xcrun simctl create native-chrome-probe "$device_type" "$runtime")"
xcrun simctl bootstatus "$udid" -b >/dev/null
xcrun simctl status_bar "$udid" override --time 9:41 --batteryState discharging --batteryLevel 100 --cellularBars 4 --wifiBars 3
for variant in light dark contrast-light contrast-dark; do
    case "$variant" in
        contrast-*) xcrun simctl ui "$udid" increase_contrast enabled ;;
        *) xcrun simctl ui "$udid" increase_contrast disabled ;;
    esac
    xcrun simctl ui "$udid" appearance "${variant#contrast-}"
    TEST_RUNNER_PROBE_OUT="$out" TEST_RUNNER_PROBE_TAG="$variant" xcodebuild test -quiet \
        -project "$work/ChromeProbe.xcodeproj" -scheme ChromeProbe \
        -destination "id=$udid" -derivedDataPath "$work/build"
done
echo "Screenshots: $out"
