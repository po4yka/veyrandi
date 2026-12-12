## Focused package tests

The initial selection passed 465 tests in four test bundles.

```sh
build-gate -- swift test --jobs 4 --filter 'NativeEntrySession|NativeAnalyticsReportTests|NativeLedger|NativeExpiredLedgerStorage|NativeSyncConflictChoiceTests|NativeSyncEngineTests|NativeSyncSession|NativeSyncKeychainRoundTripTests|NativeSyncInterruptedMergeTests|NativeRecordCSV|NativeRecordListing|NativeRecordCsv|NativePersonalAPI|NativeSpreadsheetDelivery|NativeImportReadingRules|NativeDataExport|NativeAnalysis|AnalysisWireRecordArchive|NativeConversation|NativeAskAI'
```

| Scenario | Observed coverage |
| --- | --- |
| Destination and receipt | NativeEntrySessionBoundaryTests changed the destination currency, reopened the draft, required new terms and verified the debit, credit and fee. A second destination in the same currency kept the quote. |
| Operation identity | NativeLedgerRecoveryTests lost each acknowledgement, retried the same operations and reopened at EUR 85 with two events. NativeLedgerIdentityTests rejected a receipt with a mismatched key. NativeExpiredLedgerStorageTests verified the remaining event after purge. |
| Conflict review | NativeSyncConflictChoiceTests covered both opening choices, an intervening edit, a grant change, different lifecycle states, a matching edit and interruption after acceptance. The transport used synthetic peers. |
| Delivery | NativeRecordCSVTests and NativeSpreadsheetDeliveryTests exercised current roles, a grant change during rendering, selected records, split amounts, isolated files and denied replacement. |
| Reporting | NativeAnalyticsReportTests checked the import choice, filter, Places failure and cancellation. |
| Analysis | NativeAnalysisSpendingTests and AnalysisWireRecordArchiveTests checked two closed weeks, individual account units, import exclusion, forecast totals and the saved period. |

The app uses the current development format. The tests used synthetic data. They did not connect to a live analysis provider or prove live cloud convergence. No performance result is claimed for large books.

## Integration

The first full run exposed a budget undo regression when the access grant changed. The command service now distinguishes that conflict from an unreadable result. The original budget undo assertions passed after the fix.

After integration with main at `1b21bc472`, `build-gate -- ./tools/check.sh` passed all 6,677 package tests in nine bundles. Production line coverage was 95.79% (94,346 of 98,488 lines). The check also passed lint, project consistency, repository rules, structure, privacy manifest syntax, screen text, Python tests and strict specification checks. `NativeAnalyticsSessionTests.aSlowToggleCannotReplaceTheNextSelection` verified that an earlier refresh cannot replace a later selection.

## Simulator

The first three tests passed. On inspection, the account count was too low on the review page and the transfer fee needed a clearer label. The update puts the scope before the model settings for a card and labels the fee as included. One rerun timed out in the build queue before it started. The following command adds the expense confirmation and Analytics range checks after integration.

```sh
VEYRANDI_DERIVED_DATA=.local-output/OfflineDerivedData VEYRANDI_SIMULATOR_ID=4724D9CD-B732-4337-9574-4E45E2BCDA65 build-gate -- ./tools/test-ios.sh ui VeyrandiUITests/NativeEntryTests/testFilledTransferKeepsLabelsAndPersistsBothBalancesAndFeeOnce VeyrandiUITests/NativeAskFromCardsTests VeyrandiUITests/NativeEntryTests/testSecondSameAmountShowsDuplicateHintAndSavedShowsTheSignedAmount VeyrandiUITests/NativeAnalyticsRootTests/testLeadChangesScopeAndTheCurrentPeriodCommandIsDisabledAtTheCurrentPeriod
```

The result bundle reported five passes out of five. The tests covered a transfer with a fee, an expense with a duplicate hint, the Analytics period control, the week comparison and the work card. The final English screenshots showed a EUR 102 debit, EUR 2 included fee and EUR 100 credit. The work card showed September 1 to 30 and three accounts above the keyboard. The full UI lane and physical devices were outside this selection.
