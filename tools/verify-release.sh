#!/bin/bash
# Builds the unsigned Release app and checks that DEBUG development entry points, test hooks, and the icon of a build variant are absent.
set -euo pipefail
cd "$(dirname "$0")/.."
if [ "$#" -ne 0 ]; then
    echo 'Usage: ./tools/verify-release.sh' >&2
    exit 2
fi
if [ "${VEYRANDI_SHARED_PROJECT_CHECK:-}" != 1 ]; then
    python3 tools/verify-project.py
fi
mkdir -p .local-output
derived_data=.local-output/ReleaseDerivedData
xcodebuild -jobs 4 -project Veyrandi.xcodeproj -scheme Veyrandi \
    -disableAutomaticPackageResolution -onlyUsePackageVersionsFromResolvedFile \
    -configuration Release -destination 'generic/platform=iOS Simulator' \
    -derivedDataPath "$derived_data" ARCHS=arm64 ONLY_ACTIVE_ARCH=YES CODE_SIGNING_ALLOWED=NO \
    build > .local-output/release-build.log 2>&1 || { tail -80 .local-output/release-build.log; exit 1; }
app="$derived_data/Build/Products/Release-iphonesimulator/Veyrandi.app"
test -x "$app/Veyrandi" || { echo "The Release executable is missing: $app/Veyrandi" >&2; exit 1; }
icon="$(plutil -extract CFBundleIcons.CFBundlePrimaryIcon.CFBundleIconName raw "$app/Info.plist")"
[ "$icon" = VeyrandiCoinBars ] || { echo "The Release app does not have the primary icon: $icon" >&2; exit 1; }
# The launch argument and the gallery type name appear in strings and mangled symbols when present.
# Each `-native-test-*` launch argument of the sources is a test hook that only DEBUG code reads. The list comes
# from the sources, so a new hook is covered. `-native-test-demo` is read in Release code and has no effect
# there: it needs the isolated test store, which only a DEBUG build can select.
hooks="$(grep -rhoE -e '"-native-test-[a-z0-9-]+"' App Sources Widgets Share | tr -d '"' | sort -u \
    | grep -vx -e '-native-test-demo' || true)"
if [ -z "$hooks" ]; then
    echo 'No test hook was found in the sources, so the Release check cannot cover them.' >&2
    exit 1
fi
patterns=.local-output/release-exclusions.txt
printf '%s\n' show-thinking-orbs ThinkingOrbGallery NativeTestBook show-light-optics LumenOpticsGallery > "$patterns"
# A boundary prevents a hook from matching a longer launch argument.
for hook in $hooks; do
    printf '%s([^a-z0-9-]|$)\n' "$hook" >> "$patterns"
done
if grep -rlE --binary-files=text -f "$patterns" "$app"; then
    echo 'The listed Release files contain a development marker or test hook.' >&2
    exit 1
else
    status=$?
    [ "$status" -eq 1 ] || exit "$status"
fi
echo 'Release has the primary icon and excludes development galleries and test hooks. Log: .local-output/release-build.log'
