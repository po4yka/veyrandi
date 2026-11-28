#!/bin/bash
# Builds the unsigned Release app and checks that DEBUG development entry points and test hooks are absent.
set -euo pipefail
cd "$(dirname "$0")/.."
if [ "$#" -ne 0 ]; then
    echo 'Usage: ./tools/verify-release.sh' >&2
    exit 2
fi
python3 tools/verify-project.py
mkdir -p .local-output
derived_data=.local-output/ReleaseDerivedData
xcodebuild -jobs 4 -project Veyrandi.xcodeproj -scheme Veyrandi \
    -disableAutomaticPackageResolution -onlyUsePackageVersionsFromResolvedFile \
    -configuration Release -destination 'generic/platform=iOS Simulator' \
    -derivedDataPath "$derived_data" CODE_SIGNING_ALLOWED=NO \
    build > .local-output/release-build.log 2>&1 || { tail -80 .local-output/release-build.log; exit 1; }
app="$derived_data/Build/Products/Release-iphonesimulator/Veyrandi.app"
test -x "$app/Veyrandi" || { echo "The Release executable is missing: $app/Veyrandi" >&2; exit 1; }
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
for marker in show-thinking-orbs ThinkingOrbGallery NativeTestBook show-light-optics LumenOpticsGallery; do
    if grep -rlq --binary-files=text -e "$marker" "$app"; then
        echo "The Release app contains the development marker: $marker" >&2
        exit 1
    fi
done
for hook in $hooks; do
    # A hook ends at a character that cannot continue a launch argument, so it does not match a longer one.
    if grep -rlqE --binary-files=text -e "${hook}([^a-z0-9-]|\$)" "$app"; then
        echo "The Release app contains the test hook: $hook" >&2
        exit 1
    fi
done
echo 'Release excludes development galleries and test hooks. Log: .local-output/release-build.log'
