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

## Installed Duo title result and remaining native checks

The first final Open batch (`final-20261020T070601Z-55458`) finished with one
passed test and six failed tests, with no skipped tests. The strict result
verifier rejected the batch. It is not a passed acceptance run.
`testLargestSearchTitleClearsNativeSidebarControl` passed in 53.655 seconds:
the retained search query, visible-viewport drag, keyboard, unique Close control,
and nonintersecting native title/sidebar frames were verified. The title frame
was (272.667, 35.333, 123.333, 25.333); the sidebar frame was (24, 28, 42, 40)
in a 669 by 951 window. The active inner-display image
`duo-acceptance/title-native-green.png` was inspected and shows clear controls.

Three rotation tests failed because the XCTest orientation command left the
active inner window at 669 by 951. Two lock tests did not show the expected lock
gate after the XCTest Home command. These failures do not prove their cause;
the same scenarios still need valid native execution. The Russian sheet test
failed because its native sidebar label was not recognized. Commit `35783ed3`
adds the observed Russian label, without changing selection assertions.

Manual Device Hub checks on the inner display also confirmed that the Settings
sheet retains its selected Russian language and state across landscape,
Closed, and Open transitions. The vertical Add action opens the Russian entry
chooser. Captures are in `duo-acceptance/settings-inner-landscape.png`,
`settings-closed-retained.png`, `settings-reopened-landscape.png`, and
`vertical-add-opened.png` under `.local-output`.

VoiceOver was enabled on the actual inner display. Real swipe gestures moved
the visible focus from Cancel to the form heading and then Choose method.
`duo-acceptance/voiceover-inner-focus.png` records the heading focus. Speech
output was not recorded. VoiceOver was restored to off. The actual Device Hub
Home and App Switcher controls backgrounded the open form, and selecting its
card restored the same form. The unsaved form was paused with Save draft and
close; no financial record was saved. Split View attempts reached App Switcher
but did not create a split, so Split View acceptance remains unverified.

## Completed full analysis

`build-gate -- mise exec -- env
VEYRANDI_ANALYSIS_OUTPUT_ROOT=/Volumes/SanDisk512/veyrandi-duo-validation-4pezbln5/analysis
./tools/analyze.sh` completed in an isolated PTY with exit 0. The final verifier
confirmed compiler coverage for all 1469 first-party Swift files and semantic
coverage for 1458 iOS files plus 11 host files. All eight platform groups reported
zero violations and zero serious violations. The log ends with
`Unsigned test build and Swift semantic analysis passed.`
Log: `.local-output/duo-validation/analyze-isolated-pty.log`; artifacts:
`/Volumes/SanDisk512/veyrandi-duo-validation-4pezbln5/analysis/static-analysis.Btl3Al`.
The fresh compiler and host builds preceded the test-only Russian label literal
in `35783ed3`; semantic analysis continued across that declared change. Production
code, APIs and the project graph did not change during this successful run.
The final test-driver literal is compiled and exercised by the next native run.

## V2 native runs and artifact storage

`final-v2-20261020T080413Z-90275` compiled the final Russian sidebar selector.
Its Open batch passed both required cases with zero failures or skips: title
geometry (57.524 seconds) and Russian sheets/space menu (44.687 seconds).
The parent selected Closed in Device Hub and verified the active outer display
before releasing the next phase. That batch completed with zero passed, seven
failed, and zero skipped tests. The strict verifier rejected it and stopped
before the repository check. Several failures occurred during first-account
setup, before the intended search, entry, and toolbar boundaries. Device Hub
showed outer Home while AX used an inner-sized window. The cause was not yet
established. Restarting only this dedicated Duo in Closed/Portrait produced
outer AX geometry (466 by 678) in a fresh single-case probe, but the opening
balance field still did not gain keyboard focus. This is not a passed search
or rotation check. Probe result: `closed-reboot-20261020T083915Z-4612`.

The full reference invocation ran out of safe storage margin: its result bundle
had grown to 1.8 GiB while the system volume had 2.6 GiB free and most UI cases
were still pending. Only this owned invocation and its owned diagnostic child
were interrupted. The preserved partial result reports 2788 passed, two actual
test failures, and one cancellation, with no skipped tests. It is incomplete:
`NativeAnalysisNextRequestTests/testCompletedSummaryStartsANewExplicitRequestAndRetainsBothRuns`
failed to set its account switch; `NativeBackupTests/testHiddenRestoreMasksFinancialSourceAndDestinationNames`
did not reach the system file-export destination. The cancellation was
`NativeBudgetTests/testCustomBudgetCanBeCreatedCorrectedAndReopened`.
The result bundle, log, summary, and metadata remain available. Finished bundles
were moved to the external validation volume with symlinks at their old paths;
no test evidence was deleted.

Before adding artifact routing to the supported runner, its public shell-command
harness observed four expected failures for external paths, the default root,
concurrent isolated outputs, and an unusable root. After the minimal runner
change, all 21 tests in `tools.tests.test_test_lanes` passed, including the
unchanged strict inventory and acceptance assertions. The concurrent test runs
two real controlled shell processes; it does not start a compiler or Simulator
and earns no native UI credit. `bash -n tools/test-ios.sh` and diff checks passed.
Logs: `.local-output/duo-validation/test-output-root-red.log` and
`test-output-root-green.log`.

## Final iPad result and focused outer-display keyboard check

The dedicated iPad run completed with 9 passed, 1 failed, and 0 skipped tests.
The strict verifier rejected it. Both rendered Add ink cases passed, as did
adaptive navigation, rotation cleanup, and the other large-text cases. The
Russian manual-chooser case failed its OCR semantic-text assertion: Vision
read `•Вручную` instead of `Вручную`. The parent and reviewer inspected the
exact failed crop and full native screenshot. The keyboard symbol and complete
word are visible, with no observed clipped letters. The OCR assertion was not
changed, and this result does not earn a passed iPad lane.
Result: `.local-output/tests-ipad-20261020T081914Z-93914.xcresult`.
Failed crop: `/Volumes/SanDisk512/veyrandi-duo-validation-4pezbln5/ipad-russian-chooser-attachments/23861ACD-D419-4B25-843F-D07ABCFA24AA.png`.

On the actual Closed outer display, the parent tapped the amount field and
entered `12,` using the visible software keyboard. Opening Duo and using Device
Hub Rotate Right retained the raw text, caret, and keyboard. Done and disabled
Save remained above the keyboard in each observed pose. The parent used Save
draft and close and observed the return to Overview; no financial record was
saved. Captures under `.local-output/duo-acceptance`:
`outer-keyboard-raw-comma.png`, `open-keyboard-retained-comma.png`, and
`open-rotated-keyboard-retained-comma.png`.

The external full reference run started at 08:50:39 UTC on the dedicated iPhone
17 (`3356B8E6-5831-4810-AB31-9346951BE4E9`). Its result bundle and per-run log are
under `/Volumes/SanDisk512/veyrandi-duo-validation-4pezbln5/native-results/reference-all`.
The previously failed Ask AI next-request case passed in this run. That pass
does not establish the cause of its earlier account-switch failure. Aggregate
acceptance is still pending while this run continues.

The next full repository check finished with 3141 Python tests, one failed
worker, and no import errors. The new external-output harness test inherited
`VEYRANDI_DERIVED_DATA` from the iPad wrapper while asserting the default path.
The runner correctly used the explicit override. The test now removes that
input for its default-path assertion; the existing explicit-override test is
unchanged. No runner behavior or assertion was relaxed. The check had already
passed 112 OpenSpec checks and the secret scan, but its aggregate result was
failure. Log: `.local-output/duo-validation/ipad-and-check-20261020T081911Z-93899/check.log`.
With the same inherited external DerivedData input, all 21 runner tests then
passed in 30.599 seconds. Log:
`.local-output/duo-validation/test-output-root-inherited-dd-green.log`.

## Snapshot comparison and repository check outcome

The official snapshot lane passed comparison mode: 34 passed, 0 failed,
0 skipped, and 0 expected failures. The strict result verifier accepted all
34 compiled cases. The destination was the new dedicated iPhone 17 with iOS
27.0 (`CD33A887-FE15-4F55-B573-290418987BFC`), with exact profile
`xcode27.1-ios27.0`. No baseline was recorded or changed in this run.
Result: `/Volumes/SanDisk512/veyrandi-duo-validation-4pezbln5/native-results/snapshot-comparison/tests-snapshot-20261020T091802Z-20920.xcresult`.

The repeated repository check passed all 3141 Python tests with no failed
workers or import errors, generated-project verification, skill integrity,
and privacy-manifest validation. The host Swift run passed seven test bundles
but rejected VeyrandiCardTests: two rendered-text test functions reported
11 issues because Vision threw `e5rtError(13)` while creating a precompiled
compute operation. The full check exited 1. No OCR error was converted to an
empty result, skipped assertion, or successful test. The cause remains under
investigation. Log: `.local-output/duo-validation/check-inherited-dd-final.log`.

## Closed first-account visibility diagnosis

The parent launched a new UUID-scoped synthetic store on the actual Closed
outer display in Portrait. The default demo store was left intact. After EUR,
Continue, and entering `Duo` through the software keyboard, the opening-balance
row was visually obscured by the fixed Create account bar. Native form drags
exposed the row; one tap focused it and selected the numeric keyboard. Entering
`0` enabled Create account, and that action reached the real Overview.
Captures: `duo-acceptance/closed-setup-opening-obscured.png` and
`closed-setup-opening-exposed-focused.png` under `.local-output`.
The accepted synthetic store also opened Transactions search with one Close
control and the visible keyboard. Capture:
`duo-acceptance/closed-search-keyboard-one-close.png`.

This diagnosis supports a test-driver visibility correction. It does not prove
that every earlier Closed failure has the same cause. A first strict guard
using AX viewport frames still passed before the opening-field focus failed;
that attempt is not credited as a successful visibility regression. Actual
pre-tap geometry and pixels must decide the correction.

## Measured Closed setup regression and native scrolling

The strict guard was updated to wait for observed keyboard geometry before
measuring the visible form. Its guard-only run failed as expected in 16.217
seconds: the visible viewport ended at y=311.667, while the opening field
extended to y=315.333 behind Create account. The keyboard was inside the
466 × 678 window. The guard captured the native screen before any field tap.
Result root: `/Volumes/SanDisk512/veyrandi-duo-validation-4pezbln5/native-results/setup-red-20261020T095527Z-40222`.

The driver now uses bounded native scrolling based on actual control and form
frames, then requires full containment and hittability before one tap. One drag
moved the opening field from y=293.333 to y=200.667. The installed application
accepted the actual input, created the account, and retained it through relaunch
and detail navigation. The first green run passed in 59.757 seconds. The final
helper also accepts an absent software keyboard without changing device
preferences. Its final positive runs passed on reference iPhone 17 in 53.088
seconds and actual Closed Portrait Duo in 59.779 seconds, each 1 passed, 0 failed,
and 0 skipped. Hardware-keyboard absence was not separately exercised.
Final result roots: `native-results/setup-reference-20261020T101301Z-52437` and
`native-results/setup-green-20261020T101613Z-53305` under the external validation
root above. The parent inspected the green native screenshot.

The repeated seven-case Closed batch passed both rendered Add ink cases and
failed five other cases. The Russian largest-text entry case stopped before
account creation: its EUR row overlapped the fixed Continue bar. Two lock cases
failed their expected title after XCTest Home, and two adaptive cases failed
expected window geometry after XCTest orientation requests. Those assertions
remain unchanged. This batch is not a passed acceptance run.
Result: `native-results/closed-prepared-20261020T100336Z-46848/closed-prepared.xcresult`
under the external validation root. The currency obstruction is a separate
measured driver task; the one-frame black recording does not establish its
pre-tap appearance.

## Host Vision failure boundary

A focused rerun of the unchanged host card-rendering tests reproduced the same
11 Vision issues. A separate native Swift probe used a real synthetic Simulator
PNG and the public Vision API, first with automatic device selection and then
with the CPU returned by `supportedComputeStageDevices`. Both executions threw
the same E5RT operation-creation error. Selecting the CPU is therefore not a
validated correction and no backend override was added. No test was skipped or
made tolerant of recognition failure. The host Vision cause remains unknown;
this remains a failed repository-check boundary.
Logs: `.local-output/duo-validation/host-card-vision-focused.log`,
`host-vision-device-default.log`, and `host-vision-device-cpu.log`.

## Largest Russian currency-row guard

A guard-only run of the existing largest-text Russian entry case failed in
11.002 seconds before the first EUR tap. The measured EUR row was
(20, 524.333, 362, 93.333), below the visible viewport ending at y=476.667.
The disabled Continue action started at y=476.667 and was 151.333 points high.
EUR still reported hittable, so hittability alone does not establish visibility.
Both worker and parent inspected the retained native pre-tap PNG: the initial
instructions and section heading are visible; the EUR row is covered by the
fixed action. No currency-selection tap ran in this guard-only failure.
Result root: `/Volumes/SanDisk512/veyrandi-duo-validation-4pezbln5/native-results/currency-red-20261020T102503Z-54911`.
Capture: `attachments/9E3F650C-FF76-498E-9D42-1962D11C9B3E.png`.
Geometry: `attachments/FC2B4D76-356A-43A3-88D7-99F71894ED1E.txt`.

The first generalized driver exposed EUR with one native drag, selected it once,
and reached the real account form after one enabled Continue tap. It then failed
before the opening-field tap after eight bounded drags (32.686 seconds total).
The field height was 64 points and the measured viewport height was 124.667
points, so full containment was possible. The driver reserved 44 points at each
gesture endpoint, limiting each requested drag to 36.667 points; observed travel
was only 26.667 points. After eight movements the field was still below the
viewport. This is an artificial gesture-travel restriction, not evidence of an
impossible product viewport. Both worker and parent inspected the native EUR
success and subsequent form captures. The correction keeps eight drags and the
same containment and input assertions, and derives gesture endpoint margins
from the actual viewport instead of reserving 88 points in every viewport.
Result root: `/Volumes/SanDisk512/veyrandi-duo-validation-4pezbln5/native-results/currency-green-20261020T103755Z-57197`.
EUR capture: `attachments/CEBC2D0E-4F95-43A4-87F1-4604DC00A306.png`.
Form capture: `attachments/A7489A07-647F-45E4-8E31-ED697F76525B.png`.
Form receipt: `attachments/2DBEBCF4-59CB-4E1C-9696-F8E0C0B60B0A.txt`.

The corrected endpoint geometry exposed the largest-text opening field in five
of eight allowed native movements: y=548 to y=122.333, height 64, inside viewport
y=82...206.667. Exact input `500` and real account creation succeeded. The
Russian entry case then failed its existence wait for the offscreen amount row.
The retained hierarchy showed the native entry form and selected EUR account;
only its initial context rows were materialized. The test called its existing
`revealRussianTransferField` only after waiting for that lazy row to exist.
Expose the amount with that same native helper before the existence wait;
retain the wait, keyboard, raw-value, rotation, and action assertions.
The final check wrapper was still queued when this last driver correction was
authorized; no running analysis was stopped.

## Final frozen-source checks

The final wrapper ran `check.sh` and then `analyze.sh` under one uninterrupted
`build-gate` admission. The check passed all 3141 Python tests, project
verification, integrity of 44 skills, the privacy manifest, and seven host Swift
bundles (2711 tests). VeyrandiCardTests failed: two rendered-card test functions
reported 11 issues in its 70-test run. This run reported `.nilError`, rather than
the earlier E5RT error. The log does not identify its exact originating stage;
no image-creation or Vision root cause is claimed. The aggregate check exited 1.
Log: `.local-output/duo-validation/final-check-frozen.log`.

The subsequent full analysis exited 0. Fresh iOS and host compilation covered
all 1469 first-party Swift files, including the final four UI-test changes.
Semantic coverage includes 1458 iOS files and 11 host files. The final verifier
accepted all platform groups with zero violations and zero serious violations.
Production code and test source stayed unchanged throughout this run. The
one-line lazy-row correction preceded admission of this wrapper.
Log: `.local-output/duo-validation/final-analysis-frozen.log`.
Artifacts: `/Volumes/SanDisk512/veyrandi-duo-validation-4pezbln5/analysis/static-analysis.ToQrxH`.
The wrapper's combined exit is 1 because the host check failed; that does not
change the separate successful analysis result.

The final generalized setup helper passed the real positive first-account,
relaunch, and detail journey on both destinations: Closed Portrait Duo in
62.899 seconds and reference iPhone 17 in 53.462 seconds. Each strict result
contains one passed case and no failures, skips, or expected failures.
Results: `/Volumes/SanDisk512/veyrandi-duo-validation-4pezbln5/native-results/setup-final-pair-20261020T105252Z-65964/{duo-setup,reference-setup}.xcresult`.
The last largest-text entry attempt did not start: its normal gate admission
expired after 3600 seconds, exit 75. No native test result is credited to that
queue timeout. It was queued again after the successful analysis released its
slot, without changing the gate or source.

## Actual Split View and partial-fold acceptance

Apple's [Design for iPhone Duo talk](https://developer.apple.com/videos/play/tech-talks/111466/)
explains that Split View uses the Home gesture with a drag toward a side. The
parent performed that gesture in Device Hub on the actual inner display, then
selected Settings in the other half. Veyrandi and system Settings were visibly
live side by side. Veyrandi moved its native actions and five navigation items
to the outer left edge. The parent inspected the native framebuffer capture;
content, Add, and navigation remained inside the left half and clear of the
central divider.

One Add tap opened the actual Russian chooser within Veyrandi's half. Close
returned to Overview; Transactions then opened using its native navigation
item. Settings remained visible in the right half throughout. Closing Duo kept
Transactions on the outer display. Opening it again kept Transactions in the
full inner display; the system did not restore the split pair. No claim is made
that the split arrangement itself survived closing. Partially Open also retained
Transactions, its title, search, and Add controls after the transition settled.
The parent finally restored actual Closed Portrait. No financial record was
created during these chooser and navigation checks.

Native captures under `.local-output/duo-acceptance`:
- `split-view-overview-left-settings-right.png`
- `split-view-add-chooser-left.png`
- `split-view-transactions-left-settings-right.png`
- `split-view-closed-retains-transactions.png`
- `split-view-reopened-retains-transactions.png`
- `partially-open-retains-transactions.png`

This closes the earlier inability to enter real Split View. It does not replace
remaining automated Duo rotation/Home checks or establish keyboard continuity
inside Split View. VoiceOver speech recording and an active inner camera were
not exercised. The broad Duo acceptance task stays open with these limits.

## Full reference run in progress at commit preparation

The uninterrupted external full gate is still running. Its native unit bundles
passed, and more than 100 UI cases have run. Both earlier failing Ask AI and
backup cases passed, as did the prior storage-cancelled budget case and both
background-lock continuity cases. Six UI failures are observed so far:

- Goal funding and target tests: the expected visual amount substring was not
  found in the retained goal row's AX label/value; actual text was not included
  in their failure messages.
- Investment opening recovery: the known-cost switch did not acquire value 1
  after the single native tap. This case also spent 26 minutes waiting for
  animation-completion notifications; subsequent cases resumed normal speed.
- Hidden account/transaction privacy: the account-row existence wait failed
  before the spoken-value assertions ran.
- Russian notification first grant: the expected Allow action did not appear;
  the actual system alert hierarchy and image were explicitly attached.
- Near-complete goal: the target row failed another visual-amount substring
  assertion against its AX label/value.

Goal detail currently supplies a spoken amount accessibility label, while the
three goal assertions expect a visual currency string. This source observation
is a diagnostic lead, not proof of the actual failed label or a validated fix.
Financial workflows and these assertions were not changed. Their causes remain
unresolved pending final result inspection. No complete native gate pass is
claimed. The full run uses immutable products compiled before the later
setup-driver changes; the focused final journeys validate that changed boundary.
