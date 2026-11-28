# Evidence for add-life-time-display

State on 2026-11-28, revision `12939f043` plus the uncommitted working tree. Rows marked "not covered" or "partly" keep tasks 3.1, 3.2, 3.4, 3.6, 3.7, 4.1 and 4.2 open.

## Checks that ran

| Check | Command | Exit | Log |
| --- | --- | --- | --- |
| Core tests, 26 tests | `swift build --target VeyrandiCoreTests` then `swift test --skip-build --test-product VeyrandiCoreTests --filter 'LifeTimeTests\|FinancialEquivalentTests'` | 0 | `.local-output/life-time/core-test.log` |
| Application tests, 133 tests | `swift build --target VeyrandiApplicationTests` then `swift test --skip-build --test-product VeyrandiApplicationTests --filter 'NativeLifeTimeTests\|NativePurchase'` | 0 | `.local-output/life-time/app-test.log` |
| Motion token, card and aurora contrast tests on the Simulator, 102 tests | `./tools/test-ios.sh unit VeyrandiMotionTests/MotionTokenTests VeyrandiShellTests/LumenAuroraContrastTests VeyrandiCardTests` | 0 | `.local-output/tests-unit-20261128T103013Z-33199.log` |
| UI tests, 7 tests, iPad Air 11-inch (M4) Simulator, iOS 27.0 | `./tools/test-ios.sh ui VeyrandiUITests/NativeLifeTimeUnitTests` | 0 | `.local-output/tests-ui-20261128T121050Z-52013.log`, result bundle with the same name |
| UI tests, 7 tests, iPhone 17 Pro Simulator, iOS 26.5 | same command with `VEYRANDI_SIMULATOR_ID=F3A9991E-C3F8-4712-B73B-0B12710178BC` | 0 | `.local-output/tests-ui-20261128T120422Z-68996.log` |
| UI tests and the hitch measurement, 8 tests, physical iPhone 17 Pro Max | `xcodebuild ... -destination 'platform=iOS,id=<device>' -only-testing:VeyrandiUITests/NativeLifeTimeUnitTests -only-testing:VeyrandiUITests/NativeLifeTimeUnitDeviceTests test-without-building` | 0 | `.local-output/tests-device-20261128T122920Z.log`, result bundle with the same name |
| Wording check of task 1.1 | `rg -n -i 'biological life\|life lost\|lost life' docs DESIGN.md` | 0 | Two hits, `docs/brand-research/buying-time-and-wellbeing.md:116` and `docs/insights/README.md:91`; both say what the app does not estimate, and neither conflicts with the spec |
| Build of the app and all test targets | `xcodebuild ... -scheme Veyrandi ... build-for-testing` | 0 | `.local-output/life-time/build-cli.log` |
| Lint | `./tools/lint.sh` | 0 | `.local-output/life-time/lint.log` |
| Color tokens | `python3 tools/color_tokens.py --check --gate`; `python3 tools/tests/test_design_md_colors.py` | 0 | terminal output only |
| Strict validation | `./tools/openspec.sh validate add-life-time-display --strict --no-interactive` | 0 | terminal output only |

The unit lane ran on the iPad Air 11-inch (M4) Simulator, iOS 27.0, identifier `4ACD8CCB-1826-490F-B9F9-50FA5661A410`. The device build used the owner's development team and automatic provisioning (owner authorization of 2026-11-28).

Checks that did not run: `./tools/check.sh` (the whole-package `swift test` fails on this host at the Metal compile step, a host toolchain gap), the snapshot lane, the Mac scheme, and the full `ui` lane. The existing test `NativePurchaseRateTests/testCheckNamesTheRateAndCalculatesAgainAfterSave` failed on the iPad at a currency picker tap; it is not in the iPad test list. On the iPhone 17 Pro Simulator it failed earlier, in the first-account setup, with "Neither element nor any descendant has keyboard focus" at `native.setup.opening`; this step is before the changed screen, and the cause was not examined.

## Reviews

| Review | Result |
| --- | --- |
| Money review of the Core types (`veyrandi-automation:money-reviewer`) | No blocking finding. Boundary tests added for piece pay, zero reference hours, a reverse quote and an empty total |
| Accessibility, static (`.agents/skills/ios-accessibility`) | 2 blocking and 8 should-fix findings; all fixed: full words for VoiceOver in rows, day headers and the rate page; a close control and a guard for the basis sheet; Dynamic Type limit and Large Content Viewer on the switch; a stroke for Increase Contrast; the estimate word in speech; "equivalent of" for income; "stored" for a balance. Not run: VoiceOver, Dynamic Type sizes, Increase Contrast on a Simulator or a device |
| English and Russian strings (`.agents/skills/ux-writing`, `ios-localization`) | 0 blocking. Applied: "Time"/"Время" label, "Was it worth the time?", "Money and time", pay-term messages, "в пересчёте на время", one key for each spoken summary label, rounding before the unit choice, no negative cost on the rate page and in the converter. Not applied: a no-break space between a number and its unit |
| Design (`veyrandi-automation:design-reviewer`), first pass | 2 blocking: a time hero stayed visible during the hide transition; a lint failure. Both fixed. Should-fix items fixed: one time total for all currencies on Transactions, no repeated captions under the hero, trailing switch position, a dedicated "Earning basis" page, two selecting segments, one row in the record detail, a colon before the largest-category value. Open owner questions are in the hand-over message |
| Design, second pass | 0 blocking. Fixed after it: the job choice is saved only by Save; the rate uses the reporting currency and shows its code; Save is off with no value; an Amount row for income, interest and refund records; a signed Amount; the band view is in DesignSystem; a no-break space joins a Russian number and its unit; no "Money"/"Time" voice labels on one toggle. Not fixed: the switch is about 55 pt short of the trailing edge in the iPad Transactions column (one layout change made, not rendered again); the pay-basis fields exist in two pages |
| Spec coverage (`veyrandi-automation:spec-verifier`) | 6 wrong map entries found and corrected below; tests added for the exact numbers of "Different rates change the largest category", income, interest and balance values, and Russian zero, negative and hidden card states |

## Scenario map: life-time-display

| Requirement and scenario | Evidence |
| --- | --- |
| Life-time wording: Wording of a cost | Partly. Tests assert "of your life" and "вашей жизни" (`DifferenceLifeTimeTests.summary`, `russian`; UI card label checks). No test asserts the absence of a life-shortening statement; the string review read each new string and found none |
| Default earning basis: Select a rate | `NativeLifeTimeTests.aValueBelowTwoDaysShowsHours`; UI tests with `-native-test-pay-rate 20 EUR` |
| Default earning basis: No default basis | `NativeLifeTimeTests.noBasisGivesNoLifeTime`; UI `testTheSwitchWithoutAnEarningBasisOpensItsSelectionAndKeepsMoney` (the unit stays money). The row text with no basis has no assertion: partly covered |
| Default earning basis: Saved comparison keeps its inputs | Not covered by a test. The saved work-time comparison code is not changed |
| Dated job rate: Pay changes after a purchase | `LifeTimeTests.eachPurchaseUsesThePayOfItsDateAndTheReportSumsThem`; `NativeLifeTimeTests.aPeriodSumsEachRecordAtThePayOfItsDate` |
| Dated job rate: Job with no applicable rate | `LifeTimeTests.fixedPayNeedsReferenceHours`, `piecePayAndZeroReferenceHoursFollowTheFixedPayRule`. The reason row in the record detail has no UI test |
| Period totals: Two rates in one report | `NativeLifeTimeTests.aPeriodSumsEachRecordAtThePayOfItsDate` |
| Period totals: Full refund after a raise | `LifeTimeTests.aFullRefundAfterTheRaiseReversesTheOriginalTwelveHours`; `NativeLifeTimeTests.aLinkedRefundReversesThePurchaseAtItsOriginalDate`. The Overview total uses the purchase date of a linked refund. A refund row, a day header and the Transactions summary use the refund date: not conforming for a job basis with a pay change |
| Currency: Pay and purchase in different currencies | `LifeTimeTests.payInAnotherCurrencyUsesTheQuoteOfThePurchaseDate`, `aLaterQuoteDoesNotChangeThePurchaseEquivalent`, `aJobInAnotherCurrencyUsesAQuoteStoredInTheReverseDirection` |
| Currency: Missing or future quote | `LifeTimeTests.aMissingOrFutureQuoteLeavesNoCompleteTimeTotal`; `NativeLifeTimeTests.aMissingEquivalentLeavesNoTotalOnThatSide`; `DifferenceLifeTimeTests.unavailable`. No UI test |
| Life time in cost views: Period total | Value level only: `NativeLifeTimeTests.aValueFromTwoDaysShowsDays` (4,800 at 20 gives 10 days). No screen test with these numbers |
| Life time in cost views: Cost row in the money unit | UI `testTheSwitchChangesEachRowAndReturnsInOneActionFromAnotherRoot` |
| Life time in cost views: Cost row without an earning basis | Partly covered, see "No default basis" |
| Unit of a life-time value: three scenarios | `NativeLifeTimeTests.aValueBelowOneHourShowsWholeMinutes`, `aValueBelowTwoDaysShowsHours`, `aValueFromTwoDaysShowsDays`, `theUnitFollowsTheRoundedValue` |
| Display unit scope: Screen outside the scope | Not covered by a test. Budgets, goals, debts, investments, charts, planning and the Mac app are not changed |
| Display unit switch: Select the life-time unit | UI `testTheSwitchChangesEachRowAndReturnsInOneActionFromAnotherRoot` |
| Display unit switch: Return in one action | Same UI test, from the Transactions root only |
| Display unit switch: Switch without a default earning basis | UI `testTheSwitchWithoutAnEarningBasisOpensItsSelectionAndKeepsMoney`; after a saved rate the unit is life time |
| Display unit switch: stays selected across launches | UI `testTheUnitStaysSelectedAfterARelaunchAndTheCardSpeaksRussian` |
| Life time for income and balances: Balance, Negative balance | Value level: `NativeLifeTimeTests.incomeAndInterestGiveEquivalentsAndABalanceGivesDays` (9,600 gives 20 days), `aNegativeBalanceKeepsItsSign` (-480 gives -24 hours). The account row ("20 d stored") has no UI test and no screenshot |
| Life time for income and balances: Income, Interest and mixed income | Value level: `NativeLifeTimeTests.incomeAndInterestGiveEquivalentsAndABalanceGivesDays` (2,400 gives 5 days; 240 gives 12 hours; 240 plus 240 gives 24 hours). The words "equivalent of" (`Localizer.lifeTimeRow`) have no test |
| Money widgets keep the money unit | Not covered by a test. The widget code is not changed and does not read the display unit |
| Unit switch transition: State with no color | Not covered by a test. Each value has its unit; the switch has a value and, with Increase Contrast, a stroke |
| Unit switch fallbacks: Reduce Motion | Not covered. Code path: no band, `Motion.fade` |
| Unit switch fallbacks: Hide amounts in the life-time unit | UI `testHideAmountsHidesEachLifeTimeValue` (rows, card label, no time figure on Overview). The neutral mood is in code (`\.lifeTimeUnit` is false when hidden); not asserted |
| Hide amounts in life-time views: Hidden purchase | Same UI test for rows and the Overview card; `DifferenceLifeTimeTests.hidden`. The record detail, the purchase check, the converter and the rate page with hidden amounts: not covered by a UI test |
| Hide amounts in life-time views: Reveal the period total | Not covered |
| Life time before a planned cost: Check a planned cost | UI `testThePurchaseCheckShowsTheLifeTimeWithNoQuestion` (1,440 at 20 gives "3 days of your life", no question) |
| Reflection question: Review the Overview total | UI card labels end with the question; `DifferenceLifeTimeTests.summary` |
| Reflection question: Cost of more than one day; less than one day | Partly. Threshold and "30 hours": `NativeLifeTimeTests.incomeAndInterestGiveEquivalentsAndABalanceGivesDays`, `aValueBelowTwoDaysShowsHours`. Screen: UI `testTheRecordDetailAsksTheQuestionOnlyAboveOneDay` shows the question for a cost in days and no question below 24 hours, at a rate of 1; it does not use the numbers 600 and 120 at 20 |
| Reflection question: Hidden costs on either side of the threshold | Not covered. In code the section is not built when amounts are hidden; no test compares the three details |
| Reflection question: Hide a visible reflection | Partly. The Overview card: UI hidden test and `DifferenceLifeTimeTests.hidden`, `russianStates`. The record detail: not covered |
| Money and time rate: Rate in both directions; Convert time to an amount | `LifeTimeTests.rateInBothDirections`, `ninetyMinutesConvertToThirty`. The page `NativeLifeTimeRatePage` has no UI test |

## Scenario map: summary-card

| Scenario | Evidence |
| --- | --- |
| Money-mode scenarios | Not mapped one by one. The existing suites of `VeyrandiCardTests` (`DifferenceValuesTests`, `DifferenceFlowTests`, `DifferenceLargestTests`, `DifferenceHiddenTests`, `DifferenceIncompleteTests`, `DifferenceRussianTests`, `HeroFigureTests` and others) ran unchanged and passed in the run of 102 tests |
| Difference in life-time mode | `DifferenceLifeTimeTests.difference`; UI card label "+4.1 days" |
| Zero in both display units | `DifferenceLifeTimeTests.zero` (life time); the money zero is an existing test |
| Time summary for income and expenses | `DifferenceLifeTimeTests.summary`, `forms`, `russian` |
| Different rates change the largest category | `NativeLifeTimeTests.housingAtTwentyAndFoodAtFiveNameFoodAsTheLargestInTime` (12 hours, Food with 8 hours). The card sentence and the open-Food action with these records have no test |
| VoiceOver after switching units | Partly. `DifferenceLifeTimeTests.sameRecordsInBothUnits` (period, status, caption and menu are equal in both units), `difference`, `russianStates`; UI label checks. VoiceOver itself not run |
| Hide the life-time summary | `DifferenceLifeTimeTests.hidden`; UI `testHideAmountsHidesEachLifeTimeValue` |

## Not measured and not done

- Frames of the unit change on the physical iPhone 17 Pro Max: `XCTHitchMetric` over 5 iterations, each with a change to life time and a change back to money on Overview with the example data, gave 0 hitches, 0 s of hitch duration, and a hitch time ratio of 0 ms per s (`NativeLifeTimeUnitDeviceTests.testTheUnitChangeKeepsItsFrames`). The metric counts frames that miss their deadline; it does not give the time of each frame, and no control run proved that it records a hitch in this setup.
- The motion of the band was not observed; the UI tests do not assert it. `.agents/skills/ios-motion-review` did not run.
- Each block of values (the Overview card, a transaction row, a day header, the Transactions summary, an account row) changes when the band reaches it: the delay comes from `Motion.settleTime(reaching:)`, tested in `MotionTokenTests.settleTime`. The order on the screen was not observed: a passed UI test keeps no recording. The values inside one block change together, and the record detail, the purchase check and the converter change at once.
- The aurora cross-fades under the band; it has no reveal edge.
- Dark appearance: observed on the physical iPhone 17 Pro Max (`testTheLifeTimeUnitInDarkAppearance`, attachments "Overview, money, dark", "Overview, life time, dark", "Transactions, life time, dark"); the `life` mood is clearly different from the surplus mood. No evidence at accessibility text sizes or with Increase Contrast.
- In light appearance the `life` mood was clear on Overview and on Transactions of the iPhone Simulator, and not clear on the Transactions list column of the iPad in one capture.
- A refund row, a day header and the Transactions summary use the refund date, not the purchase date.
- The Mac app and first launch are out of scope by the owner answers of 2026-11-28.
