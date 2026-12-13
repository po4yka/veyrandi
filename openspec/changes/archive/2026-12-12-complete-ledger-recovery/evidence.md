# Verification

## Ledger and reports

- 1.1. `FinancialReportHistoryTests` checked 33,333 expenses, 100,002 distinct inputs, an empty day and the source purchase of a refund. The direct input limit still applies. `LedgerIndexedExpenseTests` compared edits across pages, account changes, allocation IDs and a linked refund with full validation.
- The audit probe used one EUR account and 100,000 synthetic expenses in September. Values ran from 1 to 30 in a cycle. Three full reads each returned 100,000 rows with exact net spending of EUR 1,549,900. An empty interval returned zero rows at 33,332, 33,333 and 100,000 events.
- In memory, with Debug coverage and concurrent work on the Mac, the median for three recent records was 0.34 ms. The medians for a simple append and a note correction were 1.96 and 1.66 ms with paged access. With full event array materialization they were 72.22 and 89.90 ms. The probe used five append samples and three for other operations. The full report took 28.57 to 61.50 s. These samples do not measure cold storage or device performance.
- 1.2. `NativeSyncSessionStateTests` checked both actions after a lost review and the same command in another store. `NativeSyncConflictChoiceTests` checked both upload orders, rejection of a damaged payload, the keep action and payee placement. A local CLI book kept two events at generation four after a duplicate correction.

## Analysis and exports

- 2.1. `NativeAnalysisCardFactsTests`, `NativeAnalysisSpendingTests` and `NativeAskAIInspectionTests` checked missing rates, a reviewed rate, no partial model input and both source records after a full refund. The presentation tests checked deferred questions and estimated amounts. `NativeAskFromCardsTests` restored the work question for review after a period change.
- 2.2. `NativeDepositSettlementTests`, `NativeRecordCSVTests` and `NativeRecordListingTests` checked original values separately from account movements and allocations. The audit probe exported a retained amount of 50 EUR with zero movement. `NativeDataExportSessionBoundaryTests` delivered a second export after revocation. `NativeSpreadsheetDeliveryTests` checked stable names and separate books. Source inspection confirmed the private display hides the folder and file.

## Checks

- `build-gate -- ./tools/check.sh` passed 6,717 Swift tests and 614 tooling tests. Production line coverage was 95.86% with a 95.75% floor.
- `build-gate -- ./tools/test-ios.sh ui VeyrandiUITests/NativeAskFromCardsTests VeyrandiUITests/NativeExportScopeTests VeyrandiUITests/NativeDurableDeliveryTests VeyrandiUITests/NativeEntryTests/testRepeatRecentRequiresConfirmationBeforeCreatingAnotherRecord VeyrandiUITests/NativeEntryTests/testManualDraftSurvivesPauseAndRelaunch VeyrandiUITests/NativeEntryCategoryTests/testExplicitCategorySurvivesDraftAndExpenseCorrection` passed nine tests on the dedicated iOS 27 Simulator.
- These checks used synthetic data and test services. Live CloudKit, model services, the full UI lane, physical devices and a VoiceOver session were outside this run.
