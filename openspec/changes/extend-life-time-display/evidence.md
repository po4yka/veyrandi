# Evidence for extend-life-time-display

Tested tree: revision `e1030ba07` (main after PR #81 and PR #80). Tasks 1.1 to 6.1 name their own tests and checks; this file records task 7.1.

## Checks

| Check | Command | Exit | Log |
| --- | --- | --- | --- |
| Strict validation | `./tools/openspec.sh validate extend-life-time-display --strict --no-interactive` | 0 | `.local-output/device-check/validate.log` |
| UI test on the physical iPhone 17 Pro Max, iOS 27 | `xcodebuild -project Veyrandi.xcodeproj -scheme Veyrandi -destination "platform=iOS,id=<device>" -allowProvisioningUpdates -only-testing:VeyrandiUITests/NativeOverviewTests/testTopSpendingFollowsTheUnitAndBothTilesHide test` | 65 | `.local-output/device-check/run.log`, `run2.log` |
| Device check of the Overview root in each unit, physical iPhone 17 Pro Max | `xcrun devicectl device process launch --device <device> --terminate-existing dev.po4yka.veyrandi -- -native-test-store <uuid> -native-test-book <book> -native-test-pay-rate 20 EUR -dev.po4yka.veyrandi.display.lifeTimeUnit.<uuid> NO` (then `YES`), then `xcrun devicectl device capture screenshot` | 0 | `.local-output/device-check/overview-NO.png`, `overview-YES.png` |
| Screen tests for the scenarios that had no screen test, Simulator | `./tools/test-ios.sh ui` with the six new test methods named in the table below: 4 passed, and the holding and budget tests failed on their test steps; after the fixes, `NativeInvestmentMetadataTests/testHoldingKeepsMoneyAndItsUnitPriceInTheLifeTimeUnit` and `NativeChartTests/testBudgetKeepsMoneyWithoutAnEarningBasis` passed | 0 | `.local-output/gaps/run2.log`, `run4.log`, `run5.log` |
| Screen tests of the 6.2 fixes, Simulator, each in the worktree of its PR | `./tools/test-ios.sh ui` with `NativeOverviewTests/testOverviewAmountsFollowTheLifeTimeUnitAndHide` (PR #90, 1 passed), `NativeLifeTimeReportsTests/testTheWeekComparisonAndTheAccountsFollowTheDisplayUnit` and three tests of its class (PR #91, 4 passed), `NativeChartTests/testSubscriptionWhatIfStatesTheSavingInLifeTime` and `NativePlannedCalendarTests/testPlannedCalendarShowsAmountsInLifeTime` (PR #89, 2 passed); lint and `tools/swift_rules.py check` passed in each PR | 0 | The run logs stayed in the PR worktrees; the PR descriptions name them. Hosted CI "Check Apple source and package tests" failed on each of the three PRs and on `main` at `5aff9622e` for the production coverage floor (95.53% against 95.75%), not for a test of this change |

The UI test built and installed on the device twice, and each time the runner stopped with "Timed out while enabling automation mode" before the test started, also with the device unlocked. The root was then checked without automation: the app opened a synthetic book (an income of 1,600 and expenses of 40 and 120 in a separate test store) with the unit set by its launch argument. The example book of `-native-test-demo` keeps the unit under its own random namespace, so the launch argument cannot select its unit.

| Overview value | Money unit | Life-time unit (20 an hour) |
| --- | --- | --- |
| Difference | +€1,440.00 | +3 d |
| Earned, spent | €1,600.00, €160.00 | 3.3 days, 8 hours |
| Largest share | Groceries: €120.00 | Groceries: 6 hours |
| Daily average | €32.00 | 1.6 h |

Each time value is the money value at 20 an hour, and the unit switch shows the selected unit.

## Scenarios and their tests

A "renderer" test checks `FigureRenderer` or a `VeyrandiApplication` conversion with the scenario values; it does not prove that the screen uses that path. A "screen" test is a UI test in the life-time unit.

| Requirement | Scenario | Tests | Coverage |
| --- | --- | --- | --- |
| Display unit scope | Budget in the life-time unit | `NativeBudgetTimeTests.budgetInTime`; UI `NativeChartTests/testBudgetDetailShowsItsLimitInLifeTime`, `NativeCardSystemTests/testPlanningLeadStatesTheBudgetInLifeTime` | Renderer and screen |
| Display unit scope | Converter in the money unit | `NativeLifeTimeTests.aValueBelowTwoDaysShowsHours` (120 at 20 an hour is 6 hours), `aConverterRoundsOnlyWhenItReturnsMoneyInTheEarningCurrency`; UI `NativeSectionSheetTests/testConverterStatesTheLifeTimeInTheMoneyUnit` (120 shows 6 hours) | Value and screen |
| Display unit scope | Screen outside the scope | Mac UI `MacLedgerWindowTests/testExpenseAcrossWindowsAndRelaunch` (the balance is "100.00"; not rerun for this change) | Partial: the unit preference is in the iPhone `UserDefaults`, and a search of `Mac/` finds no read of the display unit; no test selects the unit on the iPhone first |
| Display unit scope | Investment in the life-time unit | UI `NativeInvestmentMetadataTests/testHoldingKeepsMoneyAndItsUnitPriceInTheLifeTimeUnit` (value and cost €100.00, no time) | Screen |
| Display unit scope | AI answer in the life-time unit | UI `NativeEntryTests/testAnAnswerKeepsMoneyInTheLifeTimeUnit` (in `NativeAskAIConversationTests.swift`); `testHiddenModeMasksTheAmountOfAnAnswer` covers Hide amounts | Screen |
| Values that keep money | Investment price | UI `NativeInvestmentMetadataTests/testHoldingKeepsMoneyAndItsUnitPriceInTheLifeTimeUnit` (selected unit price €20.00, no time) | Screen |
| Values that keep money | Percent of a goal | UI `NativeGoalMarkTests/testGoalMarkSpeaksThePercentAndTheReachedState`, `testGoalMarkKeepsThePercentInTheLifeTimeUnit` (30%) | Screen in each unit |
| Values that keep money | Review before a save | UI `NativeLifeTimeMoneyValuesTests/testOwedDebtIsInTimeAndItsRepaymentReviewKeepsMoney` (remaining €9,300.00, cash €200.00, no time); `NativeDebtPrivacyTests/testHiddenOrdinaryRepaymentRequiresNeutralConfirmation` covers Hide amounts | Screen |
| Time form of a figure | Owed debt | `FigureRendererTests.timeForm` (-9600 as a level is "−20 d", "−20 days"), `NativeLifeTimeTests.aNegativeBalanceKeepsItsSign`; UI `NativeLifeTimeMoneyValuesTests/testOwedDebtIsInTimeAndItsRepaymentReviewKeepsMoney` (9,600 owed shows 20 days) | Renderer and screen |
| Time form of a figure | Hidden goal | `FigureRendererTests.goalBlock`, `moneyCases`; UI `NativeLifeTimeUnitTests/testHideAmountsHidesEachLifeTimeValue` (Overview and records, not the goal screen) | Renderer; screen for other roots |
| Time form of a figure | Budget without an earning basis | `NativeLifeTimeTests.noBasisGivesNoLifeTime`, `FigureRendererTests.moneyCases`; UI `NativeLifeTimeUnitTests/testTheSwitchWithoutAnEarningBasisOpensItsSelectionAndKeepsMoney`, `NativeChartTests/testBudgetKeepsMoneyWithoutAnEarningBasis` (stored time unit, no basis: the limit is in €) | Renderer and screen |
| Comparison block in time | Pay change inside a budget period | `NativeBudgetTimeTests.payChange` | Renderer only |
| Comparison block in time | Figure with no equivalent in a block | `NativeBudgetTimeTests.noEquivalent`, `FigureRendererTests.goalBlock`, `blockFallback`, `NativeFigureTests.aBlockIsInTimeOnlyWhenEachFigureIsInTime` | Renderer only |
| Basis of a future amount | Monthly subscription | `FigureRendererTests.timeForm` (60 as a cost is "3 h"); UI `NativeChartTests/testSubscriptionWhatIfStatesTheSavingInLifeTime` (the saving, not the monthly cost) | Renderer; screen for another subscription figure |
| Basis of a future amount | Scheduled debt payment | `FigureRendererTests.timeForm` (-480 as a cost is "24 h"); UI `NativeDebtInterestTests/testDebtRowStatesTheNextPaymentInLifeTime` (the next payment in hours, other values) | Renderer and screen |
| Goals and debts in time | Goal | `FigureRendererTests.goalBlock` ("40 d", "12 d"); UI `NativeGoalTests/testGoalShowsItsTargetInLifeTime` | Renderer and screen |
| Goals and debts in time | Debt interest | `FigureRendererTests.timeForm` (1440 as a cost is "3 d") | Renderer only |
| Charts in the life-time unit | Axis of a daily chart | `NativeChartTimeAxisTests.dailyAxis`; UI `NativeLifeTimeUnitTests/testTheDailyChartPlotsTimeInTheLifeTimeUnit` | Renderer and screen |
| Charts in the life-time unit | Readout of a point | `NativeChartTimeAxisTests.readout`; UI `NativeLifeTimeReportsTests/testTheMonthStoryChartsSpeakTheirValuesInTime` | Renderer and screen |

## Review fixes (tasks 8.1 to 8.11)

The money and design reviewers ran eight rounds on the fixes. Each round reviewed the merged or open fix pull request with synthetic data, a job with a dated pay change, and linked refunds valued at their purchase date. Its major defects became the next task. The final round blocked only on major defects; the minor ones are under "Known limits".

| Round | Code under review | Major defects found | Fixed by |
| --- | --- | --- | --- |
| 1 (2026-12-06) | `main` after PR #92 | Refund parts left their period; views dropped the estimate mark; budget rows stayed in money | Tasks 8.1, 8.2, 8.3: PR #95, PR #96, PR #98 |
| 2 (2026-12-06) | PR #98 at `9d074c017` | Blocks and net figures whose sign differs; lost estimate marks | Task 8.5: PR #103 |
| 3 (2026-12-06) | PR #103 at `092323d61` | Even pace in one direction; money shares next to time | Task 8.6: PR #103 at `c584bd43f` |
| 4 (2026-12-06) | PR #103 at `c584bd43f` | Views that applied the block rule on their own | Task 8.7: PR #107 |
| 5 (2026-12-06) | PR #107 at `2bf71c7c1` | Time shown outside the shared gate; lists and charts in mixed units | Task 8.8: PR #160 |
| 6 (2026-12-13) | PR #160 at `b7bcb5263` | Ways around the gate; lost estimate marks; blocks in mixed units | Task 8.9: PR #160 at `a23b71b49` |
| 7 (2026-12-14) | PR #160 at `a23b71b49` | Lists ranked by money; zero days outside the grid block; a basis that left a closure; chart summaries with no unit | Task 8.10: PR #160 at `60284a6f1` |
| 8 (2026-12-14) | PR #160 at `60284a6f1` | Trip category rows without an over state; three lost estimate marks; a repeated story phrase | Task 8.11: PR #160 at `eb29ea213`, confirmed by a targeted check of each item |

Checks of PR #160 at `eb29ea213`, run by its author in its worktree:

| Check | Command | Result |
| --- | --- | --- |
| Package build | `build-gate -- swift build --build-tests -Xswiftc -warnings-as-errors` | Exit 0 |
| Package tests | `swift test --skip-build` with the life-time suites of VeyrandiCardTests, VeyrandiShellTests, and VeyrandiApplicationTests | 997, 122, and 227 tests passed |
| Lint | `mise exec -- ./tools/lint.sh` | Exit 0 |
| iOS test build | `xcodebuild build-for-testing` of all iOS test targets | Exit 0 |
| iOS unit tests | `./tools/test-ios.sh unit` with seven life-time classes | 92 of 92 passed |
| UI tests | `./tools/test-ios.sh ui` with 15 life-time tests on a new Simulator | 15 of 15 passed; at `60284a6f1` the 22 targeted UI tests of task 8.8 passed |

The design reviews kept their screenshots and accessibility trees under `.local-output/review-8.4/` to `.local-output/review-8.10/` of the worktree that held this change. These folders are local and not in the repository.

## Known limits

- The life-time widget formats its own time and shows no estimate mark. The widget target cannot import the figure renderer; the fitness test lists this one exception.
- The fitness test is a pattern scan, not a semantic check. A view that gates each row of a list alone, or that selects a row by money and then shows its time, passes the scan; review owns these cases.
- The per-day VoiceOver elements of the cumulative budget chart and the spoken label of the envelope "Over by" sentence were read from the accessibility tree, not heard with VoiceOver.
- No UI test opens the trip "Budget by category" rows; a unit test covers their block.
- The week-over-week list leaves out a category whose money change is zero, so its time contributions can differ from the time change.
- A goal's money target is in the goal's own currency and shows no estimate mark; its time figure shows the goal's estimate.
- The Russian spoken envelope sentence ("Сверх лимита на примерно …") reads awkwardly.

## Gaps

Three scenarios have only a renderer test: Pay change inside a budget period, Figure with no equivalent in a block, and Debt interest. Screen outside the scope has an existing Mac money test and a code search, but no test selects the unit on the iPhone and then opens the Mac app.
