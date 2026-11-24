# Evidence

Branch `claude/widget-amounts-a09597`, 2026-11-24. Code commit `ba814e10`; `main` merged in at `bac3b189`
(`b79ec1a6`) and `23a77e12` (`9b82446d`). The Simulator is a dedicated iPhone 17 with iOS 27.0.

## Commands

| Id | Command | Revision | Result |
| --- | --- | --- | --- |
| T1 | `swift test --filter SystemSurface` | `bac3b189` | exit 0; 54 tests in 9 suites passed |
| L | `./tools/lint.sh` | `bac3b189` | exit 0 |
| U | `./tools/test-ios.sh ui VeyrandiUITests/NativeTripLiveActivityTests VeyrandiUITests/NativeSurfaceLinkTests` | `bac3b189` | exit 0; 2 of 2 tests passed |
| A | `./tools/analyze.sh --changed-since 4cdfc9e0` | `4cdfc9e0` with the edits of `ba814e10` | exit 1; see "Analysis lane" |
| S | `python3 tools/verify-skills.py` | `8b513643` | exit 0; "Verified 43 skills" |
| V | `./tools/openspec.sh validate show-amounts-in-widgets --strict --no-interactive` | `23a77e12` | exit 0, valid |

The second merge of `main` (`9b82446d`) changed no file of the widgets, of `App/SystemSurfaces`, of
`Sources/VeyrandiApplication/SystemSurfaces`, or of their tests, so T1, L, and U were not run again.

## Analysis lane

`./tools/analyze.sh` stopped at its compiler-log check with one first-party warning:
`Sources/VeyrandiUI/Capture/NativeCaptureImageInput.swift:216:56: warning: passing non-Sendable parameter 'set' to
function expecting a '@Sendable' closure`. This change does not touch that file; the warning is on `main`
(`4cdfc9e0`), and the archived change `order-category-chips-by-frequency` records the same stop. Before the stop,
the fresh unsigned test builds of the `Veyrandi` and `VeyrandiStoreKit` schemes passed (`TEST BUILD SUCCEEDED` two
times), which compiles the widget extension and each changed file, with no warning in a changed file. The semantic
analysis groups of the 16 changed files did not run.

## Tasks

- 1.1: `fix-native-audit` got its evidence file and was archived on 2026-11-24, after each stated check of its 21
  tasks ran again (see its `evidence.md`). The canonical requirement "Lock Screen and StandBy output permission"
  had its text in `openspec/specs/service-models/spec.md` after that archive.
- 1.2: the audit finding is in `openspec/changes/archive/2026-11-24-fix-native-audit/design.md`: system-cached
  output needs a safe projection, because a reload request has no delivery acknowledgement. The system mask covers
  an earlier render only on a locked device. On an unlocked device an earlier render with amounts can stay after
  hidden mode or the app lock comes on, until WidgetKit renders the widget again. The owner accepted this interval
  on 2026-11-24. It is recorded in the requirement "Widget privacy state change", in `design.md` (Risks), in
  DESIGN.md section 16 (Privacy), in `docs/design/decision-log.md`, and in `docs/product-decisions.md`.
- 2.1: T1. `aWidgetShowsItsContentUnlessTheAppLockOrHiddenModeApplies` covers the three states. The audience type
  is removed, because each surface uses one rule. `theSnapshotIsRevokedWhenHiddenModeComesOnOrTheAppLockIsOn`
  covers the rule that removes the snapshot and requests the reload. The Live Activity projection test
  `activityKitReceivesOnlyDayCountAndPresentation` stays and passes.
- 2.2: T1. The snapshot carried the amounts and names before this change. `shownSnapshotCarriesTheNameAndTheAmountLeftOfTheBudget`,
  `hiddenSnapshotHoldsNoAmountAndNoFinancialMark`, `hiddenSnapshotHoldsNoSpendingCategory`, and
  `lockedSnapshotHoldsNoContent` pass. On the Simulator, the hidden snapshot file had no `amount` field.
- 3.1 and 3.2: the project has no widget unit-test target, so the task text now names the checks that ran: the
  build of the widget extension (A, U), the static review, and the captures of 4.1. The root of each widget is
  privacy sensitive when its content is shown.
- 4.1: open. Four captures match their scenarios; the capture of the system mask on a locked device is not
  possible on the Simulator (see "Captures"). The task stays unchecked, and the change stays active, until a
  physical device with a passcode shows the mask.
- 4.2: see "Privacy review".
- 4.3: S. The four "not built" notes are removed, and `skills-lock.json` has the new hashes of the changed skill
  file.
- 4.4: V.

## Captures

Synthetic data only: one account "Main" with 2500 EUR and one budget "Groceries" with a 400 EUR limit, in an
isolated test store. The images stay in the ignored `.local-output/` folder.

| Capture | Observed | Scenario |
| --- | --- | --- |
| Home Screen, Budget small | "Groceries", "€400", "Nov · Remaining", "29 days left", pace bar | Unlocked device: matches |
| Home Screen, Budget small, hidden mode on | "Groceries", "€••••", "Nov · Remaining", "29 days left", no pace mark | Hidden mode: matches |
| Lock Screen, Budget rectangular, hidden mode on | "Budget · Nov", "29 days left", no amount | Hidden mode: matches |
| Lock Screen, Budget rectangular | "Budget · Nov", "€400 left · 29 days", pace bar | Unlocked device: matches |
| Lock Screen, Budget rectangular, locked device | Not possible | Locked device: not verified |

The Simulator has no passcode, so it has no locked state with data protection, and the system does not apply the
privacy mask. After the lock button, the Lock Screen showed the same content as before. The scenario "Locked
device" needs a physical device with a passcode.

Hidden mode reached the Home Screen widget at the next render after the app wrote the snapshot and requested the
reload; the capture a few seconds later showed the masked amount.

## Privacy review

Read-only review by the project privacy reviewer on the patch of `ba814e10`. No blocker.

- Data at rest: no new data. The snapshot carried the amounts and names before this change, for the intents.
- Storage: App Group container `group.dev.po4yka.veyrandi`, file `SystemSurfaces/snapshot.json`, protection class
  `completeUntilFirstUserAuthentication`. The file is not excluded from a device backup.
- Hidden mode writes no amount, and the app lock writes no content.
- No change to logs, network, entitlements, usage descriptions, or the privacy manifest. The trip Live Activity
  is not changed.
- Low, earlier than this change, not fixed: `SystemSurfaceSnapshotWriter.removeSnapshot` ignores a file removal
  error.

## Code review

Independent static review of the patch. Fixed: two preview names; the spoken label of the hidden Budget widget
now includes the budget name; the root privacy mark now applies on each surface when content is shown, so an
inner view cannot cancel it. Not fixed, earlier than this change: with the app lock preference on, each trigger
removes the snapshot and requests a reload, which uses the reload budget.

## Not verified

- The system mask on a locked device, Always-On display, StandBy, and CarPlay: need a physical device.
- VoiceOver on a widget on a locked device.
- The interval before WidgetKit applies a reload on a device under load.
- The semantic analysis groups (see "Analysis lane"), the full `./tools/check.sh` gate, and the complete `ui`,
  `ipad`, `e2e`, and `snapshot` lanes.
