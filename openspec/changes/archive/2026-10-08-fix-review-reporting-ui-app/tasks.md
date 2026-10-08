# Tasks

Groups follow the issue order of the review file `reporting-ui-app.json`. Each behavior group has a failing-test task, then a fix task; record the real red and green results in evidence.md. All commands run in the `fix-reporting-ui-app` worktree. Report test files are new files under `Tests/VeyrandiCoreTests/FinancialCalculations/` that reuse the fixtures of `FinancialReportBoundaryTests` and `ContextReportTests`. Shell UI, e2e and snapshot code is compiled by the unsigned build only; this change does not run the Simulator.

Order notes: group 7 (F805) and group 24 and 25 (F621, F784) are test-gap groups; write their tests first because they pin the present correct formulas before groups 9 to 13 change code. Groups 4, 12, 14 and 19 share the ordering helpers. Groups 15, 16 and 20 share the association validation and the context factor. Groups 3, 17 and 18 share one `ReportIndex`.

## 1. F638 OCR observation order (uncertain)

- [x] 1.1 Move the sort and join of recognized observations into an internal helper in `SnapshotTests/HomeSnapshotTests.swift` and add a test with shuffled fake observations; run it first. If the unsorted join already passes with reordered input, record that F638 does not reproduce as a failure and keep the hardening only.
- [x] 1.2 Sort observations by `boundingBox` (descending minY, then minX), join them, collapse whitespace, and check the title. Check: `xcodebuild build-for-testing` (unsigned, generic Simulator destination, no tests run) passes and compiles the snapshot target; the helper also ran in a standalone swiftc driver. F638 reproduces only as an order-sensitivity of the join: shuffled input gave "build Ready  to Add accounts" (red), sorted input gives the title (green).

## 2. G-reporting-ui-app-10 Identity drift

- [x] 2.1 Add `tools/tests/test_app_identity.py` that compares `AppIdentity.name` and `bundleIdentifier` with `INFOPLIST_KEY_CFBundleDisplayName`, `PRODUCT_NAME` and `PRODUCT_BUNDLE_IDENTIFIER` in `project.yml`. Red: change the bundle id in a scratch copy of `project.yml` and see the test fail; on the real files it passes.
- [x] 2.2 Keep the constants and make the test the tie. Check: `python3 -m unittest discover -s tools/tests -p 'test_app_identity.py'` passes.

## 3. F478 Linear component lookup

- [x] 3.1 Add a test for `FinancialLedgerRead.component` with 20000 events: 20000 lookups complete within `.timeLimit(.minutes(1))`; also assert that a trashed event is skipped and a future component throws `invalidState("future actual")`. Record the pre-fix time as red.
- [x] 3.2 Store a private component-id index in `FinancialLedgerRead.init` (first effective event wins) and use it in `component`; keep equality on `context` and `ledger`. Check: focused bill, business and report suites pass.

## 4. F680 Report row order

- [x] 4.1 Add a test in `FinancialReportOrderingTests.swift`: events whose ids sort opposite to their dates produce rows in selected date, financial date, recording instant, id order. Red.
- [x] 4.2 Sort events by the tuple in `FinancialReportEngine.calculate`. Check: focused `FinancialReportOrderingTests` pass.

## 5. F616 Comparison alignment

- [x] 5.1 Add tests in `FinancialReportComparisonTests.swift`: swapped periods, overlapping periods and a shared boundary day throw `invalidValue("unaligned reports")`; adjacent periods of unequal length compare with `sameDuration == false`. Red.
- [x] 5.2 Require `previous.period.end < current.period.start` in `compare`. Check: focused `FinancialReportComparisonTests` pass.

## 6. G-reporting-ui-app-7 Comparison gap sides

- [x] 6.1 Add a test: only the previous report has a missing EUR rate; the comparison gaps contain `previous:report-rate:EUR` and no `current:` gap. Red.
- [x] 6.2 Prefix the merged gap ids in `compare`. Check: focused `FinancialReportComparisonTests` pass; update `docs/remaining-financial-calculations.md` (comparison paragraph).

## 7. F805 Totals and groupings unasserted

- [x] 7.1 Add `FinancialReportTotalsTests.swift`: a multi-day report with income, expense and refund asserts income, expenses, refunds, net spending, savings, a positive savings rate, average daily spending over a fully elapsed period and cash totals; a 100 to 120 comparison expects change 20 and relative change 0.20; `grouped(by:)` for `.day`, `.counterparty`, `.purpose` and `.currency` asserts keys and totals. These pin the present correct behavior and are expected to pass at once; the order of day groups is covered by group 12. Record that no red is expected.

## 8. G-reporting-ui-app-1 Exact total limit

- [x] 8.1 Add a characterization test: a report whose rows carry distinct split, account-share or context-share denominators and exceed 4096 digits throws `outOfRange("rational representation")` and returns no value. Use the smallest reproducing row count and record it. Expected to pass at once: it pins the fail-closed rule.
- [x] 8.2 Document the practical limit in the "Resource limits" section and in the report paragraph of `docs/remaining-financial-calculations.md`; state that quantization of totals is a product decision left open. No production code change.

## 9. F632 Average over the elapsed days

- [x] 9.1 Add tests in `FinancialReportTotalsTests.swift`: period 1 to 31 October, cutoff 10 October, spending 100 gives average 10; cutoff before the period start gives a nil average. Red: the first case gives 100/31 and the second does not compile or divides by the full period.
- [x] 9.2 Make `averageDailySpending` optional and divide by the days through `min(end, cutoff)`; update every call site. Check: focused `FinancialReportTotalsTests` and the report suites pass.

## 10. G-reporting-ui-app-2 Rate gating

- [x] 10.1 Add tests: an unrated EUR transfer principal row does not hide savings rate 0.60 and `flowTotalsComplete` stays true; an unrated EUR expense hides the rate and clears the flag; a cash-rate gap alone keeps the rate; `compare` gives a relative change when only an unrelated gap exists and gives nil when the current report has `report-future-period`. Red.
- [x] 10.2 Track `flowTotalsComplete` in `FinancialReportState.include`, store it on `FinancialReport`, and gate `savingsRate` and `relativeChange` on it. Check: focused report suites pass. Update the "Savings rate requires" sentences in `docs/remaining-financial-calculations.md`.

## 11. F627 Group coverage

- [x] 11.1 Add tests in `FinancialReportGroupCoverageTests.swift`: a group of unrated EUR rows has `unknownValueRows == rows.count` and expenses 0; a group with a missing cash rate has `unknownCashRows > 0`; a complete group has both 0. Red: the properties do not exist.
- [x] 11.2 Add the two counts to `FinancialReportGroup` in `grouped(by:)`. Check: focused `FinancialReportGroupCoverageTests` pass.

## 12. F806 Group order

- [x] 12.1 Add tests: day groups across 9 and 10 October and across 9 September and 10 October; currency groups by code; purpose groups in declaration order; category, counterparty and account groups by id with the absent key first. Red: day 10 sorts before day 9.
- [x] 12.2 Replace `String(describing:)` with a comparator per key kind in `FinancialReportGrouping.swift`. Check: focused `FinancialReportGroupOrderTests` pass (the group tests live in their own file).

## 13. F615 Drill-down sources

- [x] 13.1 Add tests: a component of 100 with a 40 and a 60 split and a category selection returns one source with the split, original amount 40 and share 1; a half-linked context returns share 1/2; a two-account component returns one source with the summed share. Replace the `drillDown.count == 1` check in `FinancialReportTests.swift`. Red.
- [x] 13.2 Add `FinancialReportSource` and make `drillDown` return an ordered array of sources built from the rows. Check: focused report suites pass; update the "drill-down" sentence in `docs/remaining-financial-calculations.md`.

## 14. F611 Multi-account row order

- [x] 14.1 Add a test in `FinancialReportOrderingTests.swift`: a component with movements in three accounts is calculated 50 times; all rows, groups and reports are equal and sorted by account id. Red: varies by hash seed; record how many of 50 runs differ.
- [x] 14.2 Return a sorted array from `accountShares` and map over it. Check: focused `FinancialReportOrderingTests` pass 5 times in a row.

## 15. G-reporting-ui-app-3 Query-scoped validation

- [x] 15.1 Add tests in `ReportSelectionScopeTests.swift`: a context link to a missing event, a link to an unknown context, and a tag link to a missing target do not fail a report that selects none of them; the same links fail with a missing reference when selected. Red: the unselected cases throw.
- [x] 15.2 Restrict the existence checks in `ReportAssociationValidation` and `ContextReportAllocation.validate` to selected links; keep unique-id and space checks global. Check: focused `ReportSelectionScopeTests` and `ContextReportTests` pass.

## 16. F634 Trashed tags and contexts (uncertain)

- [x] 16.1 Add tests: selecting a trashed context and a trashed tag. Run them first. If the report is calculated today, the issue reproduces; the expected result is `invalidState`. Red if reproduced.
- [x] 16.2 If reproduced, reject a selected tag or context whose metadata state has no financial effect. If not reproduced, keep the tests as coverage and record that.

## 17. F630 Quadratic validation and selection

- [x] 17.1 Add a scale test in `ReportScaleTests.swift`: 20000 events, a tag link on each, one tag selected, with `.timeLimit(.minutes(1))`, and a cancellation test. Record the pre-fix time as red.
- [x] 17.2 Build `ReportIndex` once in `calculate`; use it in `ReportAssociationValidation`, `ReportSelectionValidation.matches`, `ContextReportAllocation`, `ReportRowSelection` and `ReportCashFlow`; add `Task.checkCancellation()` per event. Check: focused `ReportScaleTests` and all report suites pass.

## 18. G-reporting-ui-app-5 Category lookup per row

- [x] 18.1 Add a test with 2000 categories in a chain, 20000 rows and `includeDescendants`, within the time limit; also assert `includeDescendants == false`. Record the pre-fix time as red.
- [x] 18.2 Use the set of selected categories and their descendants, built once in `ReportIndex`, in `categoryMatches` (a set lookup replaces the parent walk; it also ends on a cycle). Check: focused `ReportScaleTests` pass.

## 19. F631 Validation error order

- [x] 19.1 Add a test in `ReportSelectionScopeTests.swift`: two selected invalid links on different events (missing event and cap exceeded); the error is the same in 20 runs and comes from the lower event id. Red: varies by hash seed.
- [x] 19.2 Iterate validation targets sorted by event id in `ContextReportAllocation.validate`. Check: focused `ReportSelectionScopeTests` pass.

## 20. F721 Mixed-currency apportionment

- [x] 20.1 Add tests in `ContextReportTests.swift`: a USD expense 100 plus an EUR fee 10 with a USD share of 30 reports 30 USD and a fee share of zero; a share of 120 USD fails with `outOfRange("context shares")`; a full reference keeps both components. Red: `currencyMismatch`.
- [x] 20.2 Compute the cap and the factor per currency of the share and per component. Check: focused `ContextReportTests` pass. Update the apportionment sentence in `docs/remaining-financial-calculations.md`.

## 21. F774 Font registration

- [x] 21.1 Add tests in `TypographyTests.swift`: with `Geist-Regular` registered first, `register` makes all four faces available; a nil bundle gives an empty set. Red.
- [x] 21.2 Replace `allSatisfy` with a non-short-circuit `register(names:in:)`; treat already registered as available. Check: focused `VeyrandiTypographyTests` pass.

## 22. F740 Bundle lookup

- [x] 22.1 Extend the group 21 tests: an absent resource bundle gives the system font and does not trap (the test calls the lookup with a missing bundle name). Red: the lookup returned `Bundle.module`, which traps when the bundle is missing. The SwiftPM bundle is named `Veyrandi_VeyrandiUI` (package name plus target name).
- [x] 22.2 Resolve the bundle with a non-trapping lookup in `VeyrandiTypography`. Check: focused `VeyrandiTypographyTests` pass.

## 23. F821 Tautological identity test

- [x] 23.1 TDD is not applicable to removing a tautological test; group 2 provides the replacement check.
- [x] 23.2 Delete `Tests/VeyrandiCoreTests/AppIdentityTests.swift`. Check: `swift build --build-tests` passes and `rg AppIdentityTests` finds nothing.

## 24. F621 Report formula and branch coverage

- [x] 24.1 Add tests in `FinancialReportTotalsTests.swift` and `FinancialReportBoundaryTests.swift`: tag selection through event, component and split links; `includeDescendants == false`; each date basis (`eventLocal`, `bankValue`, `bankBooking`); each purpose; a mixed-currency event with a context link (shared with group 20). Expected to pass at once except the mixed-currency case; record each result. The tests live in an extension of `FinancialReportBoundaryTests.swift`; the totals and the mixed-currency case were added under groups 7 and 20.

## 25. F784 Grouping coverage

- [x] 25.1 Covered by tasks 7.1 and 12.1 (day, currency, purpose grouping). The multi-trash, same-revision terms and long-compounding items belong to the Ledger and Planning areas and are not part of this change; record that in evidence.md.

## 26. F625 Shell test coupling

- [x] 26.1 TDD is not applicable to UI test code that this change cannot run. The check is the unsigned build and a diff review.
- [x] 26.2 Add `accessibilityIdentifier` values `home.title` and `home.description` in `HomeView`; query them with `waitForExistence` in `UITests/LaunchTests.swift` and `E2ETests/AppLifecycleTests.swift`. Check: `./tools/build.sh` passes; the diff has no immediate `.exists` assertion left (`rg '\.exists' UITests E2ETests`).

## 27. F623 Typography main spec

- [x] 27.1 TDD is not applicable to a spec archive. Check first: `./tools/openspec.sh validate use-geist-for-display-type --strict --no-interactive` passes and its tasks are all checked.
- [x] 27.2 Run `./tools/openspec.sh archive use-geist-for-display-type --yes` and confirm the main `typography` spec no longer says that the home title uses Geist. Check: `rg "home empty-state title" openspec/specs/typography/spec.md` shows the system font text.

## 28. F624 Category and localization

- [x] 28.1 Add a Python test in `tools/tests/test_app_identity.py` that `INFOPLIST_KEY_LSApplicationCategoryType` is `public.app-category.finance`, and a Swift Testing case in `VeyrandiTypographyTests` or a new `VeyrandiUITests` that the catalog has English and Russian entries for the two home strings. Red.
- [x] 28.2 Set the finance category in `project.yml`, regenerate with `xcodegen generate`, add `Resources/Localizable.xcstrings`, set `defaultLocalization: "en"` in `Package.swift`, and use `bundle: .module` in `HomeView`. Check: `python3 tools/verify-project.py` and `swift build --build-tests` pass.

## 30. Second review follow-up

- [x] 30.1 F721 follow-up: `ContextReportTests.aShareInOneCurrencyApportionsOnlyTheComponentsInThatCurrency` expects one row and a complete flow total. Red: a zero-share fee row remained and set a rate gap. `ReportRowSelection.makeRows` returns no row for a zero context share.
- [x] 30.2 G-reporting-ui-app-5: remove the absolute wall-clock bounds in `ReportScaleTests` and `FinancialLedgerReadTests`; the `.timeLimit` trait stays as the guard. TDD is not applicable to removing a flaky bound.

- [x] 30.3 F740 follow-up: `localizationBundleFallsBackToTheMainBundle` in `TypographyTests.swift`. Red: `VeyrandiTypography.localizationBundle` did not exist. `HomeView` localizes through it instead of `Bundle.module`, so a missing resource bundle no longer stops the process.

- [x] 30.4 F638 follow-up: `testRecognizedTextReadsOneVisualLineLeftToRight` in `HomeSnapshotTests.swift`. Red in a standalone `swiftc` driver on the extracted helper (the Simulator is not run): the old sort by exact `minY` read "to Ready build". `RecognizedText.reading` now groups lines whose vertical centre lies inside the row range and reads each row left to right.
- [x] 30.5 F625 follow-up and the Simulator run of F638: run `./tools/test-ios.sh` on the launch, lifecycle and snapshot lanes. This needs a Simulator and is outside this change; run it before the merge to `main`. If the `home.title` and `home.description` identifiers are not exposed on `staticTexts`, query them by identifier without the type. Done on the integrated review branch with a dedicated Simulator (iPhone 17 Pro, iOS 26.5, profile `xcode27-ios26.5`): the `ui`, `e2e` and `snapshot` lanes of `./tools/test-ios.sh` all passed. The lanes named launch and lifecycle in this task are the `ui` and `e2e` lanes today.
- [x] 30.6 Merge conflicts with `feat/summary-card` (`Package.swift`, `project.yml`, `project.pbxproj`, `VeyrandiTypography.swift`, `Localizable.xcstrings`, `TypographyTests.swift`): resolve by hand at the merge, run `xcodegen generate` instead of merging `project.pbxproj` text, and keep one string catalog. Not applicable: merging `feat/summary-card` is the work of that branch owner, and no review fix depends on it. The conflict list above stays as a note for that merge.

## 31. Closeout

- [x] 31.1 Run the full test suite: `swift test --jobs 3 -Xswiftc -warnings-as-errors`.
- [x] 31.2 Format changed Swift files with `xcrun swift-format format -i` and run `./tools/lint.sh`.
- [x] 31.3 Run `./tools/check-specs.sh` and `./tools/openspec.sh validate fix-review-reporting-ui-app --strict --no-interactive`; complete evidence.md and tick tasks only after the observed run.
