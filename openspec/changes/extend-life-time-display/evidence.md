# Evidence for extend-life-time-display

Tested tree: revision `e1030ba07` (main after PR #81 and PR #80). Tasks 1.1 to 6.1 name their own tests and checks; this file records task 7.1.

## Checks

| Check | Command | Exit | Log |
| --- | --- | --- | --- |
| Strict validation | `./tools/openspec.sh validate extend-life-time-display --strict --no-interactive` | 0 | `.local-output/device-check/validate.log` |
| UI test on the physical iPhone 17 Pro Max, iOS 27 | `xcodebuild -project Veyrandi.xcodeproj -scheme Veyrandi -destination "platform=iOS,id=<device>" -allowProvisioningUpdates -only-testing:VeyrandiUITests/NativeOverviewTests/testTopSpendingFollowsTheUnitAndBothTilesHide test` | 65 | `.local-output/device-check/run.log`, `run2.log` |
| Device check of the Overview root in each unit, physical iPhone 17 Pro Max | `xcrun devicectl device process launch --device <device> --terminate-existing dev.po4yka.veyrandi -- -native-test-store <uuid> -native-test-book <book> -native-test-pay-rate 20 EUR -dev.po4yka.veyrandi.display.lifeTimeUnit.<uuid> NO` (then `YES`), then `xcrun devicectl device capture screenshot` | 0 | `.local-output/device-check/overview-NO.png`, `overview-YES.png` |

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
| Display unit scope | Converter in the money unit | `NativeLifeTimeTests.aValueBelowTwoDaysShowsHours` (120 at 20 an hour is 6 hours), `aConverterRoundsOnlyWhenItReturnsMoneyInTheEarningCurrency` | Value only; no screen test of the converter in the money unit |
| Display unit scope | Screen outside the scope | None | No test; a search of `Mac/` finds no read of the display unit |
| Display unit scope | Investment in the life-time unit | None | No test |
| Display unit scope | AI answer in the life-time unit | None | No test; `NativeAskAIConversationTests/testHiddenModeMasksTheAmountOfAnAnswer` covers Hide amounts only |
| Values that keep money | Investment price | None | No test |
| Values that keep money | Percent of a goal | `NativeGoalMarkTests/testGoalMarkSpeaksThePercentAndTheReachedState` | Screen test in the money unit only |
| Values that keep money | Review before a save | None | No test in the life-time unit; `NativeDebtPrivacyTests/testHiddenOrdinaryRepaymentRequiresNeutralConfirmation` covers Hide amounts |
| Time form of a figure | Owed debt | `FigureRendererTests.timeForm` (-9600 as a level is "−20 d", "−20 days"), `NativeLifeTimeTests.aNegativeBalanceKeepsItsSign` | Renderer only |
| Time form of a figure | Hidden goal | `FigureRendererTests.goalBlock`, `moneyCases`; UI `NativeLifeTimeUnitTests/testHideAmountsHidesEachLifeTimeValue` (Overview and records, not the goal screen) | Renderer; screen for other roots |
| Time form of a figure | Budget without an earning basis | `NativeLifeTimeTests.noBasisGivesNoLifeTime`, `FigureRendererTests.moneyCases`; UI `NativeLifeTimeUnitTests/testTheSwitchWithoutAnEarningBasisOpensItsSelectionAndKeepsMoney` | Renderer; screen for the switch, not the budget |
| Comparison block in time | Pay change inside a budget period | `NativeBudgetTimeTests.payChange` | Renderer only |
| Comparison block in time | Figure with no equivalent in a block | `NativeBudgetTimeTests.noEquivalent`, `FigureRendererTests.goalBlock`, `blockFallback`, `NativeFigureTests.aBlockIsInTimeOnlyWhenEachFigureIsInTime` | Renderer only |
| Basis of a future amount | Monthly subscription | `FigureRendererTests.timeForm` (60 as a cost is "3 h"); UI `NativeChartTests/testSubscriptionWhatIfStatesTheSavingInLifeTime` (the saving, not the monthly cost) | Renderer; screen for another subscription figure |
| Basis of a future amount | Scheduled debt payment | `FigureRendererTests.timeForm` (-480 as a cost is "24 h"); UI `NativeDebtInterestTests/testDebtRowStatesTheNextPaymentInLifeTime` (the next payment in hours, other values) | Renderer and screen |
| Goals and debts in time | Goal | `FigureRendererTests.goalBlock` ("40 d", "12 d"); UI `NativeGoalTests/testGoalShowsItsTargetInLifeTime` | Renderer and screen |
| Goals and debts in time | Debt interest | `FigureRendererTests.timeForm` (1440 as a cost is "3 d") | Renderer only |
| Charts in the life-time unit | Axis of a daily chart | `NativeChartTimeAxisTests.dailyAxis`; UI `NativeLifeTimeUnitTests/testTheDailyChartPlotsTimeInTheLifeTimeUnit` | Renderer and screen |
| Charts in the life-time unit | Readout of a point | `NativeChartTimeAxisTests.readout`; UI `NativeLifeTimeReportsTests/testTheMonthStoryChartsSpeakTheirValuesInTime` | Renderer and screen |

## Gaps

Six scenarios have no test: Screen outside the scope, Investment in the life-time unit, AI answer in the life-time unit, Investment price, Review before a save, and the life-time half of Percent of a goal. Six scenarios have only a renderer test: Converter in the money unit, Owed debt, Pay change inside a budget period, Figure with no equivalent in a block, Debt interest, and the budget half of Budget without an earning basis.
