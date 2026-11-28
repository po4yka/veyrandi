## Why

The complete `ui` lane (477 tests) takes about 11 hours of test time on one Simulator. Most tests launch an empty store and build their state through the interface (first-run setup, accounts, typed amounts, saved records) before the part that they check. The owner requires the complete lane to finish in 30 to 45 minutes of wall time on the reference Mac (14 cores, 48 GB).

## What Changes

- A DEBUG-only prepared book: a UI test names the state that it needs with `-native-test-book` together with `-native-test-store`. On the first open of the empty isolated store, the app writes the book through the application commands into the real store, then opens it. A relaunch with the same store writes nothing.
- `launchPreparedShell` in the UI test bundle. A test that checks a setup flow itself keeps it in the interface.
- Owner decision of 2026-11-26, relayed by the parent session: "all three requirements change: the fixture opens a prepared book that the DEBUG app writes through the same commands as the setup screen; the real first-account setup stays in the e2e bundle and in the UI tests that check the setup itself". The accepted-shell fixture (`launchAcceptedShell`, 79 callers in 26 files), the accepted-root audits, and the toolbar and Search fixtures open the prepared book with one synthetic EUR account at zero. The e2e bundle keeps the real setup as `launchSetUpShell`.
- The complete local `ui` lane runs its test classes on four clones of the dedicated Simulator with one build. A filtered run, every other lane, and CI keep one device.

## Real first-account setup coverage

On 2026-11-27 (this branch and the planning, capital, and records branches), the first-account screen has this UI coverage:

- Save the first account through the screen: `NativeSetupTests` (testFirstLaunchRequiresCurrencyAndAccountBeforeDashboard, testAcceptedOpeningSurvivesRelaunchAndOpensScopedDetail, testSecondAccountIsCreatedAndRetainedWithoutReplacingTheFirst) and `NativeOverviewTests/testRelaunchKeepsReplacementExampleBookAndAcceptedRecord`.
- Type into the screen without a save: `NativeLockTests/testBackgroundLockKeepsTheUnsavedFirstAccountFields`.
- Reach the screen from the example book without a save: `NativeOverviewTests` (testFirstLaunchDemoIsSeparateAndStartOwnDataPersists, testEmptyReplacementExampleKeepsExitBeforeFirstAccount).

The e2e lane (`AppLifecycleTests`, `ShellPrivacyCoverTests`) saves it through `launchSetUpShell`. No other UI test is named here as setup coverage: the area sessions move tests that type the setup only to reach their own state to prepared books.

## Capabilities

### Modified Capabilities

- `test-validation`: how UI fixtures reach the accepted application, and the worker count of the complete local `ui` lane.
- `development-workflow`: the accepted shell launch fixture.

## Impact

App DEBUG test code (`App/NativeTestBook.swift`, `App/NativeTestBookSeeding.swift`, `App/NativeFirstLaunchView.swift`), `UITests/ShellPreparedBook.swift`, `UITests/ShellPreparedBookTests.swift`, `UITests/ShellUITestSupport.swift`, two e2e files (helper rename only), `project.yml` and the generated project, `tools/test-ios.sh`, `tools/tests/test_test_lanes.py`, `docs/testing.md`, and ADRs 0006 and 0057. Release builds contain none of the test code. No production behavior, stored format, dependency, or CI change.
