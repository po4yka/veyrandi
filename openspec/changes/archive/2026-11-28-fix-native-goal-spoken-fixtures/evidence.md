# Evidence

## Observed fixture red

The unfiltered public all run at Main `8932e38dd097c84636c8ec58ce3b180d2c97d3a6` failed:

- `NativeGoalFundingTests/testExplicitGoalAssignmentIsRetainedAndDoesNotMoveCash`: 55.933 s, assertion at NativeGoalFundingTests.swift:67 after accepted assignment Save 100 and relaunch.
- `NativeGoalTests/testGoalTargetCanBeCreatedCorrectedAndReopenedWithoutChangingCash`: 42.856 s at the original AX amount check.
- `NativeOverviewRecoveryTests/testNearCompleteGoalKeepsExactOwnerValuesAndOpenRing`: 23.997 s at its first target-5000 AX amount check; funded, edit, Save and ring checks were not reached.
- `NativePlanningContrastTests/testLightGoalRegularValuesAndMeaningfulCaptionContrast`: 52.049 s at the original visible EUR300 AX existence check (line 39), before the actual-light-canvas, caption capture and system audit. The body also emitted an Invalid frame warning; the fixture correction does not resolve or waive that warning.

Current run log: `.local-output/test-ios.log`; result: `.local-output/tests-all-20261020T005516Z-38729.xcresult`. The test tree and failure AX are not yet finalized. No retained 100/200/400, complete correction, or native green credit is claimed here.

Source inspection shows NativeGoalDetail renders the symbol-form money but sets the value accessibilityLabel with OverviewPresentation.spoken, which uses Localizer.spokenMoney and the full currency name. Existing NativeSpokenMoneyTests distinguish spoken currency names from visible symbols. This supports correcting the fixture contract; it does not prove the actual persisted amounts from this failing UI run.

## Held preparation only

The separate test patch preserves every original numeric, currency, cash-500, Save, correction and relaunch assertion, with unique AX owners and complete spoken monetary-token boundaries. The Goal target correction remains 300 to 400. The Overview route retains 5000/3000 to 3001/3000/needed 1 and every Save, ring, viewport and screenshot step. Exact grouped or singular native spoken strings remain unobserved; the expected amount uses the current public full-currency-name formatter contract. Production and VoiceOver contracts are unchanged; product TDD is not applicable to this fixture-only correction. Strict validation ran before applying the reviewed test patches, as recorded below. Native qualification has not run for this correction.

## Qualification worktree application (2026-10-20)

Applied the reviewed fixture correction in the detached qualification worktree based on `8932e38dd097c84636c8ec58ce3b180d2c97d3a6`. Strict OpenSpec validation passed before the test edit. Scoped hierarchical SwiftLint, strict swift-format and `git diff --check` passed. No build or native test ran during application; all current native qualification tasks remain open.

## Light Goal fixture extension (2026-10-20)

The parent applied the reviewed unique-owner spoken-value correction to the Goal-only portion of NativePlanningContrastTests. The exact target 300 and funded 0, meaningful caption, actual light canvas, original capture sequence and unhandled system contrast audit remain mandatory. Strict validation passed for this extended four-method fixture record before the next source freeze. No corrected native method has run, and no full-audit, runtime-warning or financial-retention green is claimed.


## Source-confirmed token extension gap

Read-only review found that the Funding/Goal helpers accepted a currency-symbol
prefix such as `$100.00 euros`; their right boundary and the Overview helper also
accepted `100.00 euros−`. The existing Planning Goal helper already rejects the
same letters/numbers/currency-symbol/separator/sign set on both sides. Align only
these three weaker helpers, retaining all fixed expected numbers/currencies and
unique owners. These are direct policy counterexamples, not an executed Foundation
red/green or a production financial failure. A later gated characterization and
the complete native methods remain required; no compiler/native run is performed
by this preparation.


After strict validation, the three helpers now use the exact existing Planning
left and right boundary policy. Unique native ownership, fixed expected full
currency names and every original numeric, Save, correction, relaunch and cash
assertion are retained. Scoped swift-format, hierarchical SwiftLint and whitespace
checks returned0. The ignored FoundationGoalMoneyBoundary.swift characterization
reads either the preserved original helpers or the actual current helper source,
with69 independent positive/negative inputs in total. It requires the real build
gate. At this preparation stage it had not run or compiled; the later observed
characterization is recorded below without retroactive red-first credit.


Main18027 CI run39482273595/ui-0 separately retains the unchanged LightGoal method
failure48.113s at NativePlanningContrastTests.swift40 after target existence,
before caption/canvas measurement or contrast audit. The retained current-target
AX is unavailable in that failed export; no exact CI spoken value is invented.
The source-level visible-versus-spoken oracle mismatch remains supported, while
current complete LightGoal/audit and composed native acceptance stay open.


## Observed Foundation characterization (2026-10-21)

The parent ran the same actual source-reading harness under the machine build
gate after the three helper edits. Commands from this fixture worktree:

```sh
build-gate -- mise exec -- swift .local-output/goal-oracle-and-action-pixels-preparation/FoundationGoalMoneyBoundary.swift before /Users/po4yka/.codex/worktrees/native-fixtures-xcode271-qualification-20261020/veyrandi
build-gate -- mise exec -- swift .local-output/goal-oracle-and-action-pixels-preparation/FoundationGoalMoneyBoundary.swift current /Users/po4yka/.codex/worktrees/native-fixtures-xcode271-qualification-20261020/veyrandi
```

The preserved original patterns returned1:69 cases,22 false positives. The
current actual source patterns returned0:69 cases,zero failures. Both retained
logs include each expected/actual result. This is post-edit characterization of
the strict token policy, not an earlier red-first sequence or native financial,
AX, action-pixel, runtime-warning or persistence acceptance. Task1.4 and the
complete Goal native qualification remain open.

Harness SHA256 `a496d9bcacca328e4cc797966766f864bd54232b2a41a644d9538224a49f3f7b`.
Logs in `.local-output/goal-oracle-and-action-pixels-preparation/`: `foundation-before.log` SHA256 `e34290efca1d3ff42f959753837400dc9c075d57f94b5ea351bfa44f931c9767`; `foundation-current.log` SHA256 `cf26b057c132dba64acaf674baac2b3057328dd39ec37c8aec049b49850e38df`.

## Current bounded M5 spoken-value qualification (2026-10-26)

G5 exact ordinary GoalFunding and H6's three remaining methods now pass with unchanged independent positive spoken-money patterns, unique native owners and original financial oracles. H6 receipt `.local-output/combined-native-v6-goal_ipad_values/outcome.json`, SHA256 `91ae5d7122eb646b935bfb06a71ef4ecd8ea10dcf2e4d23a1f2393b2e793c01f`, pins source6750/`388c3a7d8d0b2eae76fa21d89138cf8177d2f56b81f0eb1a97e6a418751937e5` and completes native0/strict0/count3: Goal target98.602seconds, Overview near-complete49.326seconds and Light Goal contrast91.587seconds. SDK warnings[], complete own-AUT emitter0/events0, all final source/products/configuration/toolchain/signatures and preserved-M5/appearance/released-lease cleanup[] pass. Original600-second per-method limits are unchanged.

The target journey creates300, accepts correction400, relaunches twice and retains the exact positive400.00euros target, funded0 and original cash500. Near-complete uses exact5,000.00/3,000.00 before editing, then accepts3,001.00/3,000.00/1.00 and shows an open99% ring; its screenshot is inspected, not substituted for the public AX assertions. Light Goal retains exact300.00euros/0.00euros and its full meaningful caption on actual median255 canvas, then passes the original unhandled SDK contrast audit. The complete original images, attached AX/readiness facts, exact source hashes and limits are recorded in fix-native-goal-keyboard-completion/evidence.md. No separate final owner AX attachment or numerical contrast ratio is invented.

These observations qualify the four affected ordinary M5 methods across the G5 and H6 receipts at matching Goal source inputs, plus the separately recorded G5 largest method. They do not qualify current phone, normal public-all, full current combined check/analysis or aggregate integration; task1.4 remains open. No fixture or production bytes changed for this evidence update.

## Final check (2026-11-28)

Source: branch `claude/close-stalled-changes-bc2d49` at `1cb37ccc7`. Destination: dedicated
iPhone 17 `54BE9129-5CD3-4539-9E81-A63BF92CA2E2`, iOS 27.0 (24A434), Xcode 27.2 (27B52).
Logs are in `.local-output/close-stalled/`.

- `./tools/lint.sh`: exit 0.
- `build-gate -- ./tools/test-ios.sh ui` with the classes of eleven stalled changes (result `.local-output/tests-ui-20261128T090842Z-46334.xcresult`): exit 1; 26 of 33 tests passed. The four methods of this fixture correction passed: `NativeGoalTests/testGoalTargetCanBeCreatedCorrectedAndReopenedWithoutChangingCash` (2 min 8 s), `NativeGoalFundingTests/testExplicitGoalAssignmentIsRetainedAndDoesNotMoveCash` (2 min 16 s), `NativeOverviewRecoveryTests/testNearCompleteGoalKeepsExactOwnerValuesAndOpenRing` (1 min 17 s) and `NativePlanningContrastTests/testLightGoalRegularValuesAndMeaningfulCaptionContrast` (2 min 28 s).
- `build-gate -- ./tools/test-ios.sh large-text VeyrandiUITests/NativeGoalFundingTests/testLargestGoalInputsKeepRawAmountsAndActionsAcrossRotation VeyrandiUITests/ShellDemoHeaderTests/testRussianLargestExampleHeaderAndSearchPreserveTheExistingExit` (result `.local-output/tests-large-text-20261128T112711Z-88212.xcresult`): exit 1; 0 of 2 passed.

Gap: `NativeGoalFundingTests/testLargestGoalInputsKeepRawAmountsAndActionsAcrossRotation` failed in both runs with "The complete focused amount and its separate caption must be visible and clear." That is a keyboard layout assertion of fix-native-goal-keyboard-completion, not a spoken-amount fixture of this change. Each UI test reported the shared SDK warning `Modifying state during view update`; this change has no runtime-warning requirement.
