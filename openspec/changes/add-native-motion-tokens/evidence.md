# Evidence

## Scope

VeyrandiUI source and VeyrandiMotionTests. No app target, schema, or dependency change.

## Observed red and green

- Red: `swift build --build-tests` with `Tests/VeyrandiMotionTests/MotionTokenTests.swift` present and no `Motion` type failed with `cannot find 'Motion' in scope` (lines 20 and 21). A first version of the test wrote `Motion.seconds(.medium)`, which Swift reads as a `Duration` member; the test names `Motion.medium` now.
- Green: `swift test --filter MotionTokenTests`: 2 tests in 1 suite passed. `./tools/lint.sh` first rejected the curve field names `x1`, `y1`, `x2`, `y2` (identifier length); they are `firstX`, `firstY`, `secondX`, `secondY` now, and lint passes.
- Call sites: `NativeOverviewMotion` is removed; `NativeOverviewDailyChart` reads `Motion.settle()`, `Motion.stagger`, `Motion.medium`, and `Motion.fade`; `NativeOverviewCashFlow` reads `Motion.fade`; `DifferenceCard` reads `Motion.fade` for the show after hidden mode (its curve changes from ease-in to ease-in-out at the same 0.2 s). `rg NativeOverviewMotion Sources Tests App` finds nothing.
- Whole package: `swift test --jobs 4 --experimental-maximum-parallelization-width 4 -Xswiftc -warnings-as-errors` (the check script command) cannot build in this checkout while another session's uncommitted Shell files (`ShellState.swift`, `OverviewRoute.swift`) are mid-edit, so it ran in a plain export of the committed tree plus only this change's five Swift files: 1,710 + 70 + 231 tests, one issue, `ReportScaleTests.descendantMatchingOverADeepCategoryChainIsLinear` over its 60 s time limit while the Python suite competed for the CPU; alone it passed in 42.9 s. No motion, card, or shell test failed. `./tools/lint.sh` passes.
