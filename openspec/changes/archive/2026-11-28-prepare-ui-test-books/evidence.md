# Evidence

Host: the reference Mac (14 cores, 48 GB), shared with three other sessions. Simulators: dedicated iPhone 17,
iOS 27.0 (24A434), one worker, through the shared build slot. Times are XCTest durations in seconds.

## Time split before the change (commit 404996f7)

Twelve representative slow tests from different areas. The split adds the top-level XCUI activities of each
test; "setup" is the span from the first to the last first-run setup control.

| Test | s | launches | setup | gestures | queries | waits | typing |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| LaunchTests/testEnglishLaunchShowsFiveTabsInOrder | 37 | 1 | 18 | 8 | 11 | 6 | 3 |
| NativeBudgetTests/testCustomBudgetCanBeCreatedCorrectedAndReopened | 88 | 3 | 5 | 30 | 20 | 14 | 4 |
| NativeCapitalTests/testCapitalAccountCorrectionSurvivesRelaunch | 57 | 2 | 15 | 18 | 15 | 8 | 2 |
| NativeDebtTests/testPersonalDebtCreationAndRepayment… | 99 | 3 | 5 | 42 | 16 | 14 | 4 |
| NativeEntryTests/testManualExpenseReachesSavedAndAddAnother | 31 | 1 | 14 | 11 | 6 | 5 | 2 |
| NativeInvestmentTests/testReviewedBuyAndSell… | 144 | 2 | 5 | 69 | 24 | 22 | 17 |
| NativeRecordPageTests/testTagsRowSavesAndSurvivesRelaunch | 57 | 2 | 5 | 17 | 8 | 16 | 3 |
| NativeSubscriptionTests/testStoredCategoryShowsInDetailsAcrossARelaunch | 195 | 2 | 15 | 43 | 71 | 54 | 4 |
| NativeTransactionFiltersTests/testAmountTokenSummaryDayGroupAndHiddenMode | 94 | 1 | 6 | 30 | 28 | 24 | 5 |
| ShellNavigationTests/testAddSheetKeepsSelectionAndOpenPage | 53 | 1 | 22 | 11 | 15 | 14 | 3 |
| ShellPrivacyTests/testChoosingHideAmountsInMore… (failed on 404996f7) | 50 | 1 | 16 | 14 | 11 | 13 | 3 |
| ShellToolbarTests/testEveryRootShowsItsToolbar | 44 | 1 | 17 | 9 | 11 | 12 | 3 |

Total 949 s: launches 114 s (22 launches, about 5.2 s each), first-run setup 144 s (15 % of all; 37 % of the
Shell and Launch tests), gestures 302 s, element queries 236 s, waits 202 s, typing 52 s. Each tap or type is
about 0.3 s plus 0.3 to 0.6 s of idle wait; each predicate-expectation wait made its first check after about 1 s.
The capital session measured its 30 investment tests at 4644 s (211 s mean): about 45 % element queries in
geometry helpers and 35 % interface events that build the cash account and the holding.

## After the change (working tree after b6a2ec64, prepared accepted fixture and polling waits)

| Test | before s | after s |
| --- | ---: | ---: |
| LaunchTests/testEnglishLaunchShowsFiveTabsInOrder | 37 | 21 |
| ShellToolbarTests/testEveryRootShowsItsToolbar | 44 | 25 |
| ShellNavigationTests/testAddSheetKeepsSelectionAndOpenPage | 53 | 28 |

The callers that the modified requirements name passed on the prepared book: ShellAccessibilityTests every-root
audits 19 s and 18 s, six ShellToolbarTests 9 to 25 s, three ShellSearchTests 16 to 21 s. ShellPreparedBookTests
first open and relaunch passed in 39 s.

## Clone worker count

Six Shell classes (ShellNavigationTests, ShellPrivacyTests, ShellToolbarTests, ShellSheetTests, ShellPreparedBookTests, ShellMenuDismissalTests) on clones of one dedicated Simulator, through the shared build slot, with other sessions active:

| Workers | Tests | Failed | Test time (s) | Wall time | Load average |
| --- | --- | --- | --- | --- | --- |
| 3 | 28 | 2 | 909 | 11 min | 107 to 230 |
| 4 | 34 | 1 | 1454 | 14 min | 250 to 850 |
| 8 (parent lane) | 104 | 63 | not recorded | not recorded | about 850 |

The failure in both clone runs is `ShellSheetTests/testAddAndSettingsCloseRetainOriginAndReturnVoiceOverFocusWhenAvailable`: the clone gives no VoiceOver speech ("actual utterance: \"\"", nine no-speech observations). It passes on one device, and it passed on a clone in the final run below. The Mac was not quiet in any measurement, so a larger count on a quiet Mac is not measured. At four workers the effective speed-up was about 1.8 times one device, so the complete lane does not reach 30 to 45 minutes on this evidence.

## Final Shell and Launch run

All 17 iPhone Shell and Launch classes at 78e9d238 on four clones: 74 tests, 0 failed, 3740 s of test time in 32 min of testing (about 1.9 times one device). Tests over 60 s are listed in the report to the parent session.
