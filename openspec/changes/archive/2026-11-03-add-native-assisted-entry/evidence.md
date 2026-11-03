# Evidence

Commands ran from the worktree root on 2026-11-02.

## Host

- `swift test --filter "NativeCapture|FoundationModelsCaptureMerge"`: 37 tests in 7 suites passed (parser, currency and ambiguity, documents, review rules, envelope, summary sentence EN and RU, model merge).
- `swift test --jobs 4 -Xswiftc -warnings-as-errors` (whole package): exit 0, no recorded issues.

## Native

- `./tools/build.sh` (unsigned iOS Simulator build): passed with no warnings.
- `./tools/test-ios.sh ui VeyrandiUITests/NativeEntryTests/testTextCardReviewSavesEveryCheckedCard VeyrandiUITests/NativeEntryTests/testCloudRouteShowsTheDataBeforeAnythingIsSent` on a dedicated iPhone 17 Simulator with iOS 27.0: 2/2 passed. The first run failed because a screen-wide accessibility identifier replaced the Analyze identifier; the identifier was removed.

## Static review

An independent review found a missed ISO currency code, a retry that could save twice, a lost review on Edit in form, digits in hidden mode, main-actor image reading, ambiguous numbers and slash dates, stale task state, an early Stop, and a converter per buffer. Each one has a fix; the parser and review fixes have regression tests.

## Gates

- `./tools/openspec.sh validate add-native-assisted-entry --strict --no-interactive`: valid.
- SwiftLint `--strict` and `swift-format lint --strict` on the changed Swift files: clean.
- `python3 tools/verify-skills.py`: passed after the two skill notes changed.

## Not run

- Voice capture, the speech model download, the document camera, and the photo picker: they need a device or interaction that the Simulator tests do not cover.
- Foundation Models proposals on an eligible device.
- Russian, dark, larger text, iPad, and VoiceOver renders of the new screens.
- Save selected does not link records to a trip when Add opens from a trip; Edit in form does.
