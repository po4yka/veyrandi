# Evidence

Date: 2026-11-30. Branch `fix/life-time-followup` from main at `07c1fa6f1`. Logs are in `.local-output/` of the worktree and are not kept after the merge.

## Checks

| Check | Command | Result |
| --- | --- | --- |
| Change structure | `./tools/openspec.sh validate align-life-time-display-spec --strict --no-interactive` | Valid |
| Earlier scenarios | a script compares the scenario names of each changed requirement in the delta and in the main specification | 11 requirements, 17 new scenarios, 0 lost |
| All specifications | `npm run spec:check` | Exit 0 |
| Whitespace | `git diff --check` | Exit 0 |
| Purchase check UI test, iPad Air 11-inch (M4) Simulator, iOS 27.0 | `./tools/test-ios.sh ui VeyrandiUITests/NativeLifeTimeUnitTests/testThePurchaseCheckShowsTheLifeTimeWithNoQuestion`, three runs | Exit 0 each time, 1 of 1 passed (`tests-ui-20261130T163220Z-88936.log`, `tests-ui-20261130T163907Z-20234.log`, `tests-ui-20261130T164013Z-27861.log`) |

## Other active change

The active change `compact-root-header` also modifies "Display unit switch". After the archive, `npm run spec:check` failed with one blocking issue: its delta did not have the three new scenarios of that requirement. Its delta now carries the new sentences and the three scenarios together with its own text about the place of the switch. `./tools/openspec.sh validate compact-root-header --strict --no-interactive` reports a valid change, and `npm run spec:check` exits 0.

## Source of each changed requirement

Each statement comes from a read of the code on main. A test is named only where it asserts the statement. "Read only" means that no test asserts it.

| Requirement | Code | Test |
| --- | --- | --- |
| Life-time wording | `Sources/VeyrandiUI/SummaryCard/Localizer+LifeTime.swift` (short row form, full spoken form) | `DifferenceLifeTimeTests` for the card text; the short row form is read only |
| Default earning basis | `Sources/VeyrandiUI/Purchases/NativeEarningBasisPage.swift` (rate validation, currency of the rate, save state) | `NativeLifeTimeTests`: job priority, archived job. The validation of the page is read only |
| Dated job rate | `Sources/VeyrandiApplication/Life/NativeLifeTimeRefunds.swift` (lot date and amount) | `NativeLifeTimeTests/anUnlinkedRefundUsesItsOwnDateEvenWhenTheJobHasNoEarlierTerms`, `aSplitForeignRefundUsesEachPurchaseAndItsUncoveredRemainder` |
| Period totals across rate changes | `NativeLifeTimeRefunds.swift`, `Sources/VeyrandiUI/Overview/NativeOverviewSummaryProjection.swift` | `NativeLifeTimeTests/aMissingEquivalentLeavesNoTotalOnThatSide`, `reclassifiedRefundSplitsCanCrossPurchaseRates` |
| Life time in cost views | `Sources/VeyrandiApplication/Life/NativeLifeTimeRecord.swift`, `Sources/VeyrandiUI/Finance/NativeTransactionSummary.swift` | `NativeLifeTimeRecordTests/mixedCostUsesEveryCurrencyAndTheDirectionOfInterest`. The list summary and the day headers are read only |
| Unit of a life-time value | `Sources/VeyrandiApplication/Life/NativeLifeTime.swift` (`NativeLifeTimeValue`) | `NativeLifeTimeTests`: minutes, hours, days, the rounded value. Zero and the value that rounds to 60 minutes are read only |
| Display unit scope | `Sources/VeyrandiUI/Converter/NativeConverterSheet.swift`, `Sources/VeyrandiUI/Purchases/NativePurchaseCheckLines.swift`, `Sources/VeyrandiUI/DesignSystem/LumenAccountRow.swift` | The UI test of the purchase check runs in the life-time unit only. The converter in the money unit is read only |
| Display unit switch | `Sources/VeyrandiUI/Chrome/NativeUnitSwitch.swift`, `Sources/VeyrandiUI/Chrome/RootChrome.swift` | `NativeLifeTimeUnitTests`: the switch on another root, the selection of a basis, the relaunch. The search case and the money unit on another root are read only |
| Unit switch fallbacks | `Sources/VeyrandiUI/Shell/AppShell.swift` (the conditions of the moving effect) | `NativeLifeTimeUnitTests/testHideAmountsHidesEachLifeTimeValue`. Low Power Mode and Reduce Motion are read only |
| Reflection question | `Sources/VeyrandiUI/Finance/NativeRecordLifeTimeSection.swift`, `Sources/VeyrandiUI/SummaryCard/DifferenceCardContent+Assembly.swift` | `NativeLifeTimeUnitTests/testTheRecordDetailAsksTheQuestionOnlyAboveOneDay`, `DifferenceLifeTimeTests` |
| Money and time rate | `Sources/VeyrandiUI/Preferences/NativeLifeTimeRatePage.swift`, `NativeLifeTime.swift` (`shownMoney(forMinutes:)`) | `NativeLifeTimeTests/aConverterRoundsOnlyWhenItReturnsMoneyInTheEarningCurrency`. The six fraction digits are read only |

## The purchase check UI test

On 2026-11-28 the test failed two times on the iPad Simulator: the text "3 days of your life" did not show in the wait time. The load average of the machine was between 280 and 440 at that time. On 2026-11-30, with a load average near 13, the same test passed three times of three on the same Simulator with no change to the test or the code. The cause is the load of the machine, and the test and the code stay as they are.

## Not done

- No new test for the statements that are marked read only.
- No run of `./tools/check.sh`, of the complete `ui` lane, or of the Mac scheme: no code changed.
