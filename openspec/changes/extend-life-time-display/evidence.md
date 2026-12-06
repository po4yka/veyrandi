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

## Gaps

Three scenarios have only a renderer test: Pay change inside a budget period, Figure with no equivalent in a block, and Debt interest. Screen outside the scope has an existing Mac money test and a code search, but no test selects the unit on the iPhone and then opens the Mac app.
