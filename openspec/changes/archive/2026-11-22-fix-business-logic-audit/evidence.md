# Evidence

| Audit scenario | Regression test |
| --- | --- |
| Ordinary Trash keeps the only bank row imported. Restore after Undo and reimport cannot duplicate that row. | `NativeImportUndoTests.singleRecordTrashStaysImported`, `restoreAfterReimportIsRefused` |
| An account name shared by two open accounts requires explicit mapping and uses the selected account balance. | `NativeImportEvaluationTests.ambiguousAccountMapping` |
| Malformed spaces or apostrophes fail without altering the amount. | `NativeImportValueRulesTests.malformedSpaceAndApostropheGroups` |
| A future-linked bill stays unpaid through the cutoff and its payment appears once in the forecast. | `NativeCapForecastTests.futureLinkedPayment` |
| An earlier occurrence keeps its category after a category change. | `NativeBudgetEvenPaceTests.termsChangeAfterPayment` |
| The summary and days respect the cutoff and consumed-day rules. | `NativeChallengeCurrencyTests.summaryMatchesDayStates` |
| A week that crosses two months can make a lower monthly cap looser. | `NativeSpendingCommitmentRuleTests.monthlyCapAcrossBoundary` |
| Capital fills missing due month ends beyond the chart window. | `NativeCapitalSnapshotTests.fillsOlderMonths` |
| A linked receipt corrected to an expense no longer counts as income. | `NativeLifeRecordsTests.receiptAfterCorrection` |
| An investment conversion applies the target limit to the effective asset. | `NativeCapitalRecordsTests.convertedAssetTargetLimit` |
| Only accepted links count through the cutoff. Links survive archive and restore, and unlink removes the association. | `NativeSubscriptionStatusTests.paidThisYear`, `NativeSubscriptionPreparationTests.chargeLinkRoundTrip` |

- `build-gate -- swift test --jobs 4` passed all 5,301 tests at `71ee51534`. All audit scenarios above passed.
- `build-gate -- ./tools/build.sh` passed with Xcode 27.2 and XcodeGen 2.46.0. No installed-app UI test ran for these changes.
- Strict SwiftLint and swift-format passed for the changed Swift files. `git diff --check` passed.
- `npm run spec:check` passed with OpenSpec 2.0.0 for 57 current items and 279 archived items.
