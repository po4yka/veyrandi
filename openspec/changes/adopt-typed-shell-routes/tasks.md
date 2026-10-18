# Tasks

## 1. Route model and Codable dates

- [x] 1.1 Add a failing package test in `Tests/VeyrandiCoreTests` that round-trips `FinancialDate` and `FinancialDateRange` through `JSONEncoder`; observe the compile error red, then add synthesized `Codable` in `Sources/VeyrandiCore/Domain/Primitives/FinancialDate.swift` and observe green with `swift test --filter FinancialDate`.
- [x] 1.2 Add failing tests in `Tests/VeyrandiShellTests/ShellStateNavigationTests.swift` for every new `ShellRoute` and `OverviewRoute` case: `destination` returns the carried root, `setPath` filters by it, `open` selects the destination and pushes once, and the Codable round trip holds; observe red, then add the cases in `Shell/ShellRoute.swift` and the matching `ShellRouteView` branches that show the existing pages; observe green with `swift test --filter ShellStateNavigationTests`.

## 2. Overview result holder and recovery

- [x] 2.1 Add a failing test `NativeOverviewSnapshotSessionTests` that publishes a snapshot, reads it, and clears it; observe red, then add `NativeOverviewSnapshotSession`, its `@Entry` environment value, and its creation in `App/NativeAppView.swift`; observe green.
- [x] 2.2 Make `NativeOverviewScreen` publish `current` after each `reload()` and publish `nil` when `current` becomes `nil`; verify with `./tools/build.sh` and by opening Overview in the Simulator with the existing `NativeOverviewTests` subset that checks the dashboard renders.
- [x] 2.3 Give the pushed Overview pages (`NativeOverviewCashFlowDetail`, `NativeOverviewCashFlowList`, `NativeOverviewDaysList`, `NativeOverviewSourceRecords`, `NativeOverviewCategories` full list, `NativeOverviewUpcomingList`, `NativeOverviewCapitalHistory`, `NativeOverviewPositions`, unavailable values) an initializer that takes the route selector and resolves the subject from the holder, with the recovery text when the subject is absent; verify with `./tools/build.sh`.

## 3. Overview pushes become routes

- [x] 3.1 Add a failing UI test in `UITests/NativeOverviewTests.swift`: open a chart day, open "Show operations", send the app to the background and back, and assert the records page is still on top; observe red on the dedicated iPhone Simulator.
- [x] 3.2 Replace every push in `NativeOverviewScreen`, `NativeOverviewCashFlow` (including the four `isPresented` destinations), `NativeOverviewDaysList`, `NativeOverviewCashFlowList`, `NativeOverviewSources`, `NativeOverviewCategories`, `NativeOverviewFlowChart`, `NativeOverviewFlowSourceRow`, `NativeOverviewTile`, and `NativeOverviewCapitalDetail` with `shell.open` or `NavigationLink(value:)`; narrow the `selected` reset to period or currency changes; remove the `selection` binding from the days list; identify categories by `categoryID` and `isOther`; observe 3.1 green.
- [x] 3.3 Add a UI test: open the top weekly category records page, send the app to the background and back, and assert the same record identifiers are listed; the records page shows the generic "Category" title, so identifiers are the observable subject. Observe green after 3.2; record whether the pre-migration run was red.
- [x] 3.4 Move the "Currency and rates" sheet onto the unavailable values page; add a UI test that adds the missing rate from that page and asserts the page stays open; observe red then green.
- [x] 3.5 Replace the pushes in `OverviewContent/NativeOverviewTripsSection.swift` (trips list, trip card, list rows) and `NativeOverviewInsightSection.swift` with routes; add a UI test that closes a trip from its detail and asserts the same trip is shown as closed; observe red then green.

## 4. Planning, Capital, Analytics pushes become routes

- [x] 4.1 Add a failing UI test in `UITests/NativeBudgetTests.swift`: open a budget detail, select Overview, select Planning, assert the detail is still on top; observe red, then replace the three pushes in `PlanningRoot.swift` with `NavigationLink(value:)`; observe green.
- [x] 4.2 Replace the two pushes in `CapitalRoot.swift` and the budget, subscription, and debt pushes in `NativeOverviewCapitalDetail.swift` with routes that carry the current root; add a UI test that opens a debt from the Overview net worth page and asserts the Capital tab still shows its root; observe red then green.
- [x] 4.3 Replace the push in `Analysis/NativeAnalysisHistory.swift` with `.analytics(.historyRun(runID))`; move the Ask AI cancellation from `onDisappear` to an `onChange` of the Analytics path; add a DEBUG `slow` mode to the controlled analysis model (first request instant, later requests held 20 seconds) and a UI test that opens a history run during a running generation and asserts the generation completes; observe red then green.
- [x] 4.4 Run `grep -rn "NavigationLink {" Sources/VeyrandiUI` and `grep -rn "navigationDestination(isPresented" Sources/VeyrandiUI` and verify that every remaining site is inside a sheet stack; record the list in `evidence.md`.

## 5. Focus return with an origin

- [x] 5.1 Add failing tests in `Tests/VeyrandiShellTests/ShellSheetFocusReturnTests.swift`: `present(_:from:)` records origin and top route; `sheetDidDismiss` requests focus only when selection and top route are unchanged; no request after a programmatic pop; observe red, then change `ShellSheetFocusReturn`, `ShellState.present`, `sheetDidDismiss`, and remove the `sheet.didSet` recorder; observe green.
- [x] 5.2 Update `returnSheetFocus(destination:origin:)` and every shell-sheet presenter (avatar, Add button, space menu, trip detail Add, cash flow panel card and currency button, Overview difference card and currency button; the Overview "Add account" sheet is a local sheet, not a shell sheet); XCUITest cannot observe VoiceOver focus, so the focus request is covered by the package tests of 5.1 and a UI test only proves that Settings opened from the space menu closes back to the same root; record that spoken focus needs a manual VoiceOver check.

## 6. Per-destination presentation state

- [x] 6.1 Add failing tests in `Tests/VeyrandiShellTests` for `ShellState.overviewMonth` and `ShellState.transactions` defaults, survival across `selection` changes, and reset on a new state; observe red, then add the stored properties and `ShellState+Presentation.swift`; observe green.
- [x] 6.2 Bind `TransactionsRoot` and `NativeOverviewScreen` to the shell-owned state; add a UI test that types a query on Transactions, changes tab and back, and asserts the query and selection; add a UI test that selects an earlier month and rotates a regular-width phone (iPhone 17 Pro Max, whose landscape width is regular) and asserts the month; both are regression guards (the behavior holds with view state while the tab content is not rebuilt), so record green only.

## 7. Integration checks

- [x] 7.1 Run `./tools/check.sh` and `./tools/analyze.sh`; fix any lint budget overrun from the larger `ShellRoute` and `ShellRouteView` by splitting files; record results in `evidence.md`.
- [ ] 7.2 Run `./tools/test-ios.sh all` on the dedicated iPhone and `./tools/test-ios.sh ipad` on the dedicated iPad; run the snapshot comparison and confirm no image changed; record the passed counts in `evidence.md`.
- [x] 7.3 Update `docs/architecture/application-structure.md` navigation paragraph and `openspec/changes/add-app-navigation-shell/design.md` decision 3 note on untyped links to state that every push is a route; verify links with `git diff --check`.
