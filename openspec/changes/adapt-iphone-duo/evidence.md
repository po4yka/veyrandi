# Evidence

## Scope and environment

Implementation worktree: `/Users/po4yka/GitRep/veyrandi-iphone-duo`.
Initial base: `47d26e78`. The primary checkout's untracked research note and
photo remain outside this change.

The user installed Xcode 27.1 at `/Applications/Xcode.app`. Observed commands:
`xcodebuild -version` reports `27.1 / 27A9275`; `xcrun --sdk iphoneos
--show-sdk-version` reports `27.1`. The initial Simulator inventory contains
iOS 18.3.1, 18.5, 26.5 and 27.0. Xcode Components installed iOS 27.1 build
24A94425. Its actual `supportedDeviceTypes` contains only iPhone Duo; creating an
iPhone 17 with this runtime fails with error 403. The separate reference profile
therefore uses iPhone 17 / iOS 27.0 (24A434) with Xcode 27.1 / SDK 27.1.
No global Xcode selection or existing Simulator data was changed
by this task.

## Toolchain and rendering-profile TDD

- Red: `python3 -m unittest discover -s tools/tests -p test_ci_ios.py -k identity_and_setup`
  rejects the new exact `27A9275 / 27.1` metadata before the pin update.
- Red: `python3 -m unittest discover -s tools/tests -p test_snapshot_environment.py`
  fails `test_duo_toolchain_selects_distinct_reviewed_profile` with an unsupported
  rendering environment before the separate profile is registered.
- Green: metadata inspection (2 tests), snapshot environment (5 tests), execution
  configuration (4 tests), and workflow contracts (5 tests) pass after the pin update.
- The first complete CI Python suite ran 62 tests with one dirty-source signature
  failure while parallel edits were active. Its assertion was not changed.
  `python3 -m unittest discover -s tools/tests -p test_ci_ios.py -k test_product_link_to_another_session_is_rejected`
  then passed (1 test). Final source acceptance is still pending.
- After observing the Duo-only runtime, the corrected reference pins passed six
  snapshot-environment, nine Simulator-ownership, four execution-configuration,
  and two metadata tests. Guards reject substituting Duo for the reference phone.

## Native implementation and acceptance

The new installed-app navigation test ran against the unchanged shell on the
dedicated iPhone 18 Pro Max / iOS 27.0 Simulator
`8B8BC60E-7F65-47CB-BD33-008CBFD41248`.
`testWidthChangesKeepTheAnalyticsPageAndAllDestinations` failed for the expected
missing sidebar, then passed after width-based placement: red 1 failed / 0 passed,
green 1 passed / 0 failed, zero skipped in both. The green method took 139.148 s.
Both runs used:

```sh
build-gate -- xcodebuild -jobs 4 -project Veyrandi.xcodeproj -scheme Veyrandi \
  -configuration Debug \
  -destination 'platform=iOS Simulator,id=8B8BC60E-7F65-47CB-BD33-008CBFD41248' \
  -disableAutomaticPackageResolution -onlyUsePackageVersionsFromResolvedFile \
  -derivedDataPath .local-output/DuoNavigationDerivedData \
  -resultBundlePath .local-output/duo-navigation/green.xcresult \
  CODE_SIGNING_ALLOWED=YES CODE_SIGN_IDENTITY=- DEVELOPMENT_TEAM= \
  -parallel-testing-enabled NO -only-testing:VeyrandiUITests/ShellAdaptiveNavigationTests test
```

The red run used `red.xcresult`. Logs and summaries stay in the same directory.
Ordinary-phone rotation is regression evidence, not evidence of Duo folding or
reserved regions. The initial app-only landscape capture was malformed; the
test now captures `XCUIScreen.main`. The repeat `visual-green.xcresult` passed
both cases, zero failed or skipped: search 120.635 s, navigation 173.681 s.
The corrected landscape and both portrait captures were reviewed. The landscape
shows the complete native sidebar and retained Ask AI page. The second test
verifies retained search input and one native Close across rotation.

The Add label change is a structural refactor that retains the same native
action, localized title, image rasterization, and accessibility identifier.
Existing action, localization, and ink tests are the public regression boundary;
a private label-style test would not prove native toolbar behavior.

No change to the regular-iPad search cancellation condition is justified by source
inspection: the active shell spec requires a sole native field cancellation
control on regular-width ordinary iPhones. Actual Duo search acceptance remains
required before introducing a different cancellation action.

## Completed checks

- `./tools/openspec.sh validate adapt-iphone-duo --strict --no-interactive`: passed
  before production changes and again after adding the exact-toolchain contract.
- `./tools/check-specs.sh`: passed for active/canonical and archived specs;
  the archive phase reports 112 passed, zero failed.
- Targeted Swift formatting, SwiftLint, Python compilation, and `git diff --check`
  passed for the owned edits. Full repository, native, visual, and delivery
  results will be recorded after execution.
- `build-gate -- mise exec -- ./tools/build.sh`: passed on SDK 27.1; unsigned
  Simulator build only. Log: `.local-output/duo-validation/build.log`.
- The first `check.sh` stopped for the missing per-worktree mockup browser cache.
  `python3 tools/mockup_browser.py install` then verified the pinned browser.
  The complete check is queued again.
- `analyze.sh` compiled all 1469 first-party files and verified both iOS and host
  compiler inputs, but received SIGTERM during semantic analysis. A second attempt
  received SIGTERM while waiting for the machine gate. Neither is a passed
  analysis result. Logs are retained; only this task's interrupted compiler
  outputs were removed to reclaim space.
- The third full analysis also received SIGTERM during SwiftLint, after both fresh
  compiler builds and complete platform planning. No compiler or analyzer diagnostic
  preceded the signal. Script inspection and the system log did not identify the
  sender. This is still not a passed semantic-analysis result.

## SDK 27.1 screenshot candidates

`build-gate -- env VEYRANDI_SIMULATOR_ID=3356B8E6-5831-4810-AB31-9346951BE4E9
mise exec -- ./tools/record-snapshots.sh` verified all 31 intentional recording
failures and three passing readability tests. Result:
`.local-output/recording-20261020T054422Z-23841.xcresult`.
All 31 candidates in `SnapshotTests/Baselines/xcode27.1-ios27.0` were reviewed
individually: the parent reviewed cards, shell references, hero overflow, and
account chip; a sub-agent reviewed the 11 orb references and privacy cover.
No clipping or lost text was found. These component references do not prove
installed-app navigation, VoiceOver, animation timing, or Duo pose behavior.
Comparison mode is pending in the full reference Simulator run.

## Duo manual observations so far

Dedicated Duo: `8C0D5811-B97C-4A37-BD7A-890E54018A44`, iOS 27.1 / 24A94425.
Device Hub native Closed, Open, Partially Open, and rotation controls were used.
Observed open landscape: five-destination native sidebar, available icon-only
Add, vertical native toolbar, and content clear of the system status region.
Observed closed-to-open active search: entered `Q` remains in the focused field
with the keyboard; one native cancellation control returns to Transactions.
Observed unfinished entry: raw `12.` survives open, closed, and partially open
poses with the keyboard; Save remains disabled and no record is created.
The draft was explicitly paused with Save draft and close.
With amounts hidden, transaction accessibility names omit amounts and direction.
The actual App Switcher card becomes an opaque Veyrandi cover on the open display.
At the largest Dynamic Type setting, active search exposes a title/sidebar-toggle
collision. A new installed-app geometry regression is queued before its fix.
The queued full reference run was cancelled before compilation because of this
new defect; it is not acceptance evidence.
Initial `simctl io screenshot` captures selected inactive display 1 and were
black on the open device. Open-device captures require `--display=3`.

## Largest-search regression preparation

`duo-title-red.xcresult` failed during first-account keyboard input at the
largest system text setting. It did not reach the title boundary. System text
size was restored to the normal value 3 on this dedicated device. The test now
creates the real first account normally, then restarts the same store with the
existing largest-text launch option.

`duo-title-red-2.xcresult` then passed setup but failed native root selection.
Its actual hierarchy exposes the sidebar button with label `Toggle sidebar`
and no `ToggleSidebar` identifier. The shared test helper now recognizes both
observed native representations. This is a test-driver correction, not a product
fix or a passed title regression. The title test also requires an identifiable
sidebar control when native tabs are absent, instead of silently omitting the
collision assertion. The geometry regression is repeated before changing
`RootChrome`.

The worktree integrated concurrent main commit `f6bc813a` through local merge
`56644b50`. Exact CI metadata assertions and export fixture changes are preserved.
Historical screenshot profiles retain their original complete tuples; only
`xcode27.1-ios27.0` uses the new compiler. Both affected OpenSpec changes passed
strict validation after reconciling this profile decision.

`duo-title-red-3.xcresult` reached Transactions, but failed the existing
selected-control assertion after Duo automatically collapsed the sidebar. The
helper now opens the native sidebar for that same assertion, verifies the actual
selected control, and closes the sidebar again. It does not substitute content
existence for selection.

`duo-title-red-4.xcresult` passed the largest-text search test before the product
fix (1 passed, zero failed or skipped). The empty-query title was below the bar:
window 669 by 951, title (20, 82, 356, 71.667), sidebar (24, 28, 42, 40). This is
not a product red. Its XCUIScreen image is black because that API captures the
inactive Duo display; its AX geometry remains usable. The earlier active-display
manual capture `duo-acceptance/large-text-title-overlap.png` shows the real
collapsed-title collision. Automated pre-fix reproduction has not yet reached
that state; no automated red is claimed for the title fix.

The minimal product change selects native `.inline` only for active regular-width
Transactions search. Other states keep `.large`. Source formatting, strict
SwiftLint and strict OpenSpec validation passed. Installed-app green and a
settled active-display visual check are still required.

The fifth attempt stopped before title geometry because the full list was not
hittable with the software keyboard present. The test driver now calculates
the visible scroll viewport from actual list, window, navigation-bar and keyboard
frames, then performs the real drag there. Title geometry assertions remain
unchanged. That precondition failure is not credited as a product red.
