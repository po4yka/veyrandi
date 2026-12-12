## Focused tests

The following command passed 203 tests across four bundles. The tests use synthetic books and a local sync transport.

```sh
build-gate -- swift test --jobs 4 --experimental-maximum-parallelization-width 4 --enable-code-coverage -Xswiftc -Xllvm -Xswiftc -instrprof-atomic-counter-update-all -Xswiftc -warnings-as-errors --filter 'NativeStaleReviewAbandonTests|NativeAnalysisCardFactsTests|NativeRecordListingTests|NativeDataDeliveryTests|NativePersonalAPIRowsAndFileTests|NativeDataExportSessionTests|NativeEntrySessionTests|NativeEntrySessionBoundaryTests|NativeEntryDraftTests|NativeEntryPreparationTests|NativeSyncConflictChoiceTests|NativeSyncSessionBehaviorTests|NativeDataExportSessionBoundaryTests|NativeRecordCSVTests|NativeSpreadsheetDeliveryTests|NativeAskAIPresentationTests|NativeAnalysisSessionTests|NativeAnalysisSpendingTests|AnalysisWireRecordArchiveTests'
```

- `NativeSyncConflictChoiceTests` exercised opposite choices after reopening the store, a changed grant, related payees and places, and two rates for a USD 100 expense. The accepted debit left EUR 405. `NativeStaleReviewAbandonTests` discarded the other store's review with and without a matching local receipt.
- `NativeDataExportSessionBoundaryTests` revoked access while the attempt was being saved. The session returned no file and recorded cancellation. `NativeRecordCSVTests` checked the split rows. `NativeRecordListingTests` checked that only the source statement included the fee allocation. This checks the data supplied to the PDF renderer.
- `NativeAnalysisCardFactsTests` checked a EUR 125 cost and 6.25 hours, rejected invented hours and excluded unrelated expenses. It also checked the weekly result after archival and conversion across two categories. `NativeAskAIPresentationTests` checked renewed review and refusal after a change of store or grant. These checks did not send requests to a provider.
- `NativeEntrySessionTests.aPausedQuoteCannotFollowAReusedUnitID` changed an unused destination from USD to GEL. The stale save failed. On resume the app kept the EUR amount and fee and cleared both exchange fields. `NativeEntryDraftTests` checked the currency on disk.

## Simulator

The first result bundle contained seven passing tests. The run included a selector with the wrong class name for history. The second run used the correct class and its result bundle contained the missing test. Both bundles were checked against the intended test names. These commands select the eight cases.

```sh
VEYRANDI_DERIVED_DATA=.local-output/OfflineDerivedData VEYRANDI_SIMULATOR_ID=4724D9CD-B732-4337-9574-4E45E2BCDA65 build-gate -- ./tools/test-ios.sh ui VeyrandiUITests/NativeEntryTests/testFilledTransferKeepsLabelsAndPersistsBothBalancesAndFeeOnce VeyrandiUITests/NativeAskFromCardsTests VeyrandiUITests/NativeEntryTests/testSecondSameAmountShowsDuplicateHintAndSavedShowsTheSignedAmount VeyrandiUITests/NativeAnalyticsRootTests/testLeadChangesScopeAndTheCurrentPeriodCommandIsDisabledAtTheCurrentPeriod VeyrandiUITests/NativeDurableDeliveryTests/testReviewedCSVIsSavedAndVerifiedByActualFileExporter VeyrandiUITests/NativeAnalysisAmbiguousAccountTests/testTwoEURAccountsRequireExplicitRevealBeforeContextSelection
VEYRANDI_DERIVED_DATA=.local-output/OfflineDerivedData VEYRANDI_SIMULATOR_ID=4724D9CD-B732-4337-9574-4E45E2BCDA65 build-gate -- ./tools/test-ios.sh ui VeyrandiUITests/NativeEntryTests/testQuestionShowsACheckedAnswerEvidenceAndADurableHistory
```

The tests covered a transfer with a fee, a duplicate expense, the current period, two card flows, CSV delivery through the system file exporter, account selection and saved answer history. The work card showed the September 2026 period and net pay above the keyboard. The question was empty. The CSV test checked the saved bytes.

These checks used the dedicated Simulator. They did not run the full UI suite, use physical devices or measure live cloud convergence.

## Follow-up review

A work comparison can change when the person edits a price or their pay without writing a ledger event. The new approval test failed on both routes before the fix. The device and cloud paths now require the person to confirm the work snapshot. With this change, the four approval tests and three spending history tests passed. The SwiftData test reopened the saved answer with EUR 125, 6.25 hours, the original period and the same consent scope. It observed no model calls.

A second focused run passed 260 tests across four bundles with the following selection.

```sh
build-gate -- swift test --jobs 4 --experimental-maximum-parallelization-width 4 --enable-code-coverage -Xswiftc -Xllvm -Xswiftc -instrprof-atomic-counter-update-all -Xswiftc -warnings-as-errors --filter 'NativeStaleReviewAbandonTests|NativeAnalysisCardFactsTests|NativeRecordListingTests|NativeDataDeliveryTests|NativePersonalAPIRowsAndFileTests|NativeDataExportSessionTests|NativeEntrySessionTests|NativeEntrySessionBoundaryTests|NativeEntryDraftTests|NativeEntryPreparationTests|NativeSyncConflictChoiceTests|NativeSyncSessionBehaviorTests|NativeDataExportSessionBoundaryTests|NativeRecordCSVTests|NativeSpreadsheetDeliveryTests|NativeAskAIPresentationTests|NativeAnalysisSessionTests|NativeAnalysisSpendingTests|AnalysisWireRecordArchiveTests|NativeAnalysisPrivacyTests|NativeAnalysisApprovalTests|NativeAnalysisHistoryTests|NativeAnalysisSpendingHistoryTests|NativeConversation'
```

The checks distinguish estimated amounts from exact amounts for each week and category. They cover the prompt, checked answer, saved answer and English and Russian display and accessibility strings. The tests compare the strings supplied to VoiceOver. They do not check audio output.

During a concurrent source edit, an intermediate simulator build failed to link the changed conversation value initializer. It executed zero tests and does not count as verification.

## Integrated checks

`build-gate -- ./tools/check.sh` passed the repository checks and 6,690 package tests in nine bundles. Production line coverage was 95.83% (94,680 of 98,795 lines). The floor stayed at 95.75%.

The final Simulator run used the corrected selector and passed all eight cases in one result bundle.

```sh
VEYRANDI_DERIVED_DATA=.local-output/OfflineDerivedData VEYRANDI_SIMULATOR_ID=4724D9CD-B732-4337-9574-4E45E2BCDA65 build-gate -- ./tools/test-ios.sh ui VeyrandiUITests/NativeEntryTests/testFilledTransferKeepsLabelsAndPersistsBothBalancesAndFeeOnce VeyrandiUITests/NativeAskFromCardsTests VeyrandiUITests/NativeEntryTests/testSecondSameAmountShowsDuplicateHintAndSavedShowsTheSignedAmount VeyrandiUITests/NativeAnalyticsRootTests/testLeadChangesScopeAndTheCurrentPeriodCommandIsDisabledAtTheCurrentPeriod VeyrandiUITests/NativeDurableDeliveryTests/testReviewedCSVIsSavedAndVerifiedByActualFileExporter VeyrandiUITests/NativeAnalysisAmbiguousAccountTests/testTwoEURAccountsRequireExplicitRevealBeforeContextSelection VeyrandiUITests/NativeEntryTests/testQuestionShowsACheckedAnswerEvidenceAndADurableHistory
```

The work test entered a question and opened the review. The screenshot showed EUR 1,600.00, 80 hours and net pay for September 2026. The test cancelled and checked that no answer appeared. It did not send a live request or exercise that sheet with hidden amounts.
