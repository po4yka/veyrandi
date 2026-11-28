# Evidence for add-life-time-display

Tested tree: revision `3dbc7d9e9` (the code did not change after the runs below). The owner made the task checks narrower on 2026-11-28; `design.md` records that decision.

## Checks

| Check | Command | Exit | Log |
| --- | --- | --- | --- |
| Core tests, 26 | `swift build --target VeyrandiCoreTests`, then `swift test --skip-build --test-product VeyrandiCoreTests --filter 'LifeTimeTests\|FinancialEquivalentTests'` | 0 | `.local-output/life-time/core-test.log` |
| Application tests, 133 | `swift build --target VeyrandiApplicationTests`, then `swift test --skip-build --test-product VeyrandiApplicationTests --filter 'NativeLifeTimeTests\|NativePurchase'` | 0 | `.local-output/life-time/app-test.log` |
| Motion, card and aurora contrast tests, 102, iPad Air 11-inch (M4) Simulator | `./tools/test-ios.sh unit VeyrandiMotionTests/MotionTokenTests VeyrandiShellTests/LumenAuroraContrastTests VeyrandiCardTests` | 0 | `.local-output/tests-unit-20261128T103013Z-33199.log` |
| UI tests, 7, iPad Air 11-inch (M4) Simulator, iOS 27.0 | `./tools/test-ios.sh ui VeyrandiUITests/NativeLifeTimeUnitTests` | 0 | `.local-output/tests-ui-20261128T121050Z-52013.log` |
| UI tests, 7, iPhone 17 Pro Simulator, iOS 26.5 | same command | 0 | `.local-output/tests-ui-20261128T120422Z-68996.log` |
| UI tests and hitch measurement, 8, physical iPhone 17 Pro Max | `xcodebuild ... -destination 'platform=iOS,id=<device>' -only-testing:VeyrandiUITests/NativeLifeTimeUnitTests -only-testing:VeyrandiUITests/NativeLifeTimeUnitDeviceTests test-without-building` | 0 | `.local-output/tests-device-20261128T122920Z.log` |
| Lint | `./tools/lint.sh` | 0 | `.local-output/life-time/lint.log` |
| Strict validation | `./tools/openspec.sh validate add-life-time-display --strict --no-interactive` | 0 | terminal output |

`./tools/check.sh` did not run: the whole-package `swift test` fails on this host at the Metal compile step.

## Reviews

Money review of the Core types, accessibility (static), English and Russian strings, and design (two passes): each ended with no blocking finding after the fixes.

## Requirements and their tests

| Requirement | Tests |
| --- | --- |
| Life-time wording | `DifferenceLifeTimeTests.summary`, `russian`; UI card labels in English and Russian |
| Default earning basis | `NativeLifeTimeTests.aSelectedJobHasPriorityOverAnEnteredRate`, `anArchivedOrMissingJobFallsBackToTheEnteredRate`, `noBasisGivesNoLifeTime`; UI `testTheSwitchWithoutAnEarningBasisOpensItsSelectionAndKeepsMoney` |
| Dated job rate | `LifeTimeTests.eachPurchaseUsesThePayOfItsDateAndTheReportSumsThem`, `fixedPayNeedsReferenceHours`, `piecePayAndZeroReferenceHoursFollowTheFixedPayRule` |
| Period totals across rate changes | `NativeLifeTimeTests.aPeriodSumsEachRecordAtThePayOfItsDate`, `aLinkedRefundReversesThePurchaseAtItsOriginalDate` |
| Currency of the earning basis | `LifeTimeTests.payInAnotherCurrencyUsesTheQuoteOfThePurchaseDate`, `aLaterQuoteDoesNotChangeThePurchaseEquivalent`, `aMissingOrFutureQuoteLeavesNoCompleteTimeTotal` |
| Life time in cost views | UI `testTheSwitchChangesEachRowAndReturnsInOneActionFromAnotherRoot`; `NativeLifeTimeTests.aValueFromTwoDaysShowsDays` |
| Unit of a life-time value | `NativeLifeTimeTests.aValueBelowOneHourShowsWholeMinutes`, `aValueBelowTwoDaysShowsHours`, `aValueFromTwoDaysShowsDays`, `theUnitFollowsTheRoundedValue` |
| Display unit scope | No test |
| Display unit switch | UI `testTheSwitchChangesEachRowAndReturnsInOneActionFromAnotherRoot`, `testTheUnitStaysSelectedAfterARelaunchAndTheCardSpeaksRussian` |
| Life time for income and balances | `NativeLifeTimeTests.incomeAndInterestGiveEquivalentsAndABalanceGivesDays`, `aNegativeBalanceKeepsItsSign`; no screen test |
| Money widgets keep the money unit | No test; the widget code is not changed |
| Unit switch transition | `MotionTokenTests.settleTime`; hitch measurement on the device; the order of the change on the screen was not observed |
| Unit switch fallbacks | UI `testHideAmountsHidesEachLifeTimeValue`; Reduce Motion has no test |
| Hide amounts in life-time views | UI `testHideAmountsHidesEachLifeTimeValue`; `DifferenceLifeTimeTests.hidden`, `russianStates` |
| Life time before a planned cost | UI `testThePurchaseCheckShowsTheLifeTimeWithNoQuestion` |
| Reflection question | UI `testTheRecordDetailAsksTheQuestionOnlyAboveOneDay`; `DifferenceLifeTimeTests.summary`, `hidden` |
| Money and time rate | `LifeTimeTests.rateInBothDirections`, `ninetyMinutesConvertToThirty`; the page has no screen test |
| Summary card in the life-time unit | `DifferenceLifeTimeTests` (9 tests); `NativeLifeTimeTests.housingAtTwentyAndFoodAtFiveNameFoodAsTheLargestInTime`; the existing card suites passed unchanged |

## Device

On the physical iPhone 17 Pro Max, `XCTHitchMetric` over 5 iterations of a change to life time and back gave 0 hitches (`NativeLifeTimeUnitDeviceTests.testTheUnitChangeKeepsItsFrames`). The metric counts frames that miss their deadline; it does not give the time of each frame. In dark appearance on the device the `life` mood is clearly different from the money moods.

## Known limits

- The page "Money and time", the account row in life time, Reduce Motion, widgets and the screens outside the scope have no screen test.
- A refund row, a day header and the Transactions summary use the refund date; the Overview total uses the purchase date.
- The aurora changes mood with a cross-fade under the band.
- No run at accessibility text sizes or with Increase Contrast; VoiceOver was not run.
