# Design

## Context

See proposal.md for motivation and `.local-output/audits/ios27-navigation-and-concurrency-audit.md` findings N1 to N5, N10 and N23 for the evidence. Current state, verified on 2026-10-17:

- `DestinationStack` binds `NavigationStack(path:)` to `ShellState.paths[destination]` and declares one `navigationDestination(for: ShellRoute.self)` whose body is `ShellRouteView`. `ShellRoute` has five cases: Ask AI, account unit, transaction event, trash, trashed record.
- 46 `NavigationLink { destination }` sites and 4 `navigationDestination(isPresented:)` sites exist. Those inside their own sheet stacks (Settings, export, restore, evidence, currency, trip and insight editors, Add) are correct and stay. The 35 sites inside `DestinationStack` are the subject of this change (list in the audit, appendix A).
- `NativeOverviewScreen` computes `NativeOverviewSnapshot` in view `@State` through a detached task keyed by `NativeOverviewInput` (basis plus query). `NativeOverviewQuery` hashes `valuationInstant`, which is `now`, and `now` is reset on every `scenePhase == .active`. Pushed Overview pages take the snapshot by value; `NativeOverviewCashFlow` resets `selected` on every query change, which removes the "Show operations" link under its pushed page.
- `ShellState.sheet.didSet` records `ShellSheetFocusReturn(destination, sheet)`. `sheetDidDismiss` requests focus only when `path(for:).isEmpty`. `SheetFocusReturnModifier` is attached to the root avatar and the root Add button only.
- `FinancialDate` and `FinancialDateRange` are `Hashable, Sendable` but not `Codable`. `ShellRoute` is `Codable` and `ShellStateNavigationTests.codableRoundTrip` depends on that.
- Package code is nonisolated by default; `ShellState` is `@MainActor @Observable`. SwiftLint limits: 400 lines per file, 200 per type, 50 per function.

## Goals / Non-Goals

**Goals:**

- One source of truth for what is pushed: `ShellState.paths`. Every push inside a destination stack goes through `shell.open` or `NavigationLink(value:)`.
- Overview pages key on identifiers (day, period, category, kind) and read the current result; recalculation refreshes them instead of popping them.
- Focus return and the "already on top" check become correct because the model sees every page.
- Per-destination presentation state (Overview month, Transactions query, filters, search presentation, selection) is owned outside the view tree.

**Non-Goals:**

- Persisting routes or presentation state across launches (`SceneStorage` mirror stays a later change; design D3 of the shell keeps a relaunch on Overview).
- Changing which pages exist, their content, or their chrome.
- Fixing `NativeAppView.onChange(of: shell.sheet)` timing, `.id(ledger.spaceID)`, Transactions actions during search, or the `onDisappear` cancellations outside Ask AI history (audit N6 to N9, N11 to N26). N6 is covered only as far as the history push becomes a route and the Ask AI page stops cancelling on `onDisappear`; scene-phase cancellation stays.
- Editor sheets (budget, goal, cash budget, subscription, debt, investment forms). They are sheets, not pushes, and their drafts are owned by sessions.

## Decisions

### 1. Route vocabulary: identifiers and scope only

`ShellRoute` gains these cases. Every identifier is the raw `UUID`, as the existing cases do, so `Codable` and `Sendable` hold without changes to `EntityID`.

| Case | Page | Notes |
| --- | --- | --- |
| `.accounts(root:spaceID:)` | `NativeAccountList` | Overview "Accounts" source list |
| `.budget(root:spaceID:budgetID:)` | `NativeBudgetDetail` or `NativeCashBudgetDetail` | The page selects by the budget mode; the route does not encode the mode |
| `.goal(root:spaceID:goalID:)` | `NativeGoalDetail` | |
| `.subscription(root:spaceID:ownerID:)` | `NativeSubscriptionDetail` | |
| `.debt(root:spaceID:debtID:)` | `NativeDebtDetail` | |
| `.investment(root:spaceID:positionID:)` | `NativeInvestmentDetail` | |
| `.overview(spaceID:OverviewRoute)` | Overview drill-downs | Always in the Overview stack |
| `.analytics(.historyRun(runID))` | `NativeAnalysisHistoryDetail` | Extends the existing `AnalyticsRoute` |

`OverviewRoute: Hashable, Codable, Sendable` has: `.cashFlowDetail`, `.flowList`, `.days`, `.dayRecords(FinancialDate)`, `.flowRecords(FlowKind)` with `income` and `expense`, `.categoryRecords(CategorySelector)` where the selector is `categoryID: UUID?`, `isOther: Bool`, `scope: .month | .week`, `.categories(scope)`, `.upcoming`, `.capitalHistory`, `.positions(liabilities: Bool)`, `.unavailableValues`, `.trips`, `.trip(UUID)`, `.workInsight`. The Overview month is not in the route: the Overview root owns the month (decision 4), and a pushed page cannot outlive a month change because the picker is on the root.

`FinancialDate` and `FinancialDateRange` gain `Codable` in Core with the synthesized conformance. Pre-release policy: no custom coding keys for compatibility.

Alternative: carry `Set<UUID>` of event identifiers in the records routes. Rejected: a month category can hold hundreds of identifiers, the set is a calculated result, and an edit would leave the page on stale identifiers.

### 2. Overview pages read a published result

A small holder `NativeOverviewSnapshotSession` (`@MainActor @Observable`, one stored `snapshot: NativeOverviewSnapshot?`) is created in `NativeAppView` next to `NativeOverviewContentSession` and injected through an `@Entry` environment value. `NativeOverviewScreen` stays the only calculator and publishes its `current` snapshot into the holder after each successful `reload()`; it publishes `nil` when `current` becomes `nil` (month or currency change, failure). Pushed Overview pages read the holder and resolve their subject from it: the day by `FinancialDate`, the category by `categoryID` and `isOther` within the selected scope, the income or expense rows by kind, the trip by identifier from `NativeOverviewContentSession.value.trips` (already so). A page whose subject resolves to nothing shows the existing recovery text pattern ("… is no longer available.") with the system back control.

Why a holder instead of recomputing per page: one calculation per month, the same values on the root and the page, and no second detached task per push. Why not the environment from the root: `navigationDestination(for:)` lives in `DestinationStack`, so destinations do not see environment values set inside the root's subtree. Why not move `navigationDestination(for:)` into each root: five copies of the modifier and the route switch would depend on the root's environment, which the design of the shell deliberately avoided.

`NativeOverviewCashFlow` keeps `selected` as chart selection state but no longer removes the "Show operations" control under a pushed page: the control becomes `shell.open(.overview(spaceID, .dayRecords(selected)))`. The reset of `selected` on `snapshot.query` change narrows to a change of `period` or `reportingCurrency`, so a return to the foreground keeps the chart selection as the comment at `NativeOverviewScreen.swift:57-58` already promises. `NativeOverviewDaysList` loses its `selection` binding and pushes `.dayRecords(day)`.

`NativeOverviewCategories` and `NativeOverviewFlowChart` identify categories by `categoryID` with `isOther` as the fallback identity for the "Other" row, not by `offset`.

The "Review unavailable values" page becomes `.unavailableValues`; its "Currency and rates" sheet moves onto the page.

### 3. Focus return with an origin

`ShellSheetFocusReturn` gains `origin: String` (the accessibility identifier of the presenting control) and `route: ShellRoute?` (the top route of the destination at presentation time). `ShellState.present(_:from:)` records both. `sheetDidDismiss` requests focus when the selection is unchanged and the current top route equals the recorded route; the `path(for:).isEmpty` guard goes away. `returnSheetFocus(destination:sheet:origin:)` claims focus only when the origin matches. Presenters: avatar, Add button, space menu, trip detail Add, cash flow panel and cash flow currency controls, Overview "Add account".

The didSet on `sheet` that records a pending return without an origin is removed; every presenter calls `present(_:from:)`. `SettingsSheet` and `AddSheet` set `state.sheet = nil` through `dismiss()`, which is unchanged.

### 4. Per-destination presentation state

`ShellState` gains `overviewMonth: Date` and `transactions: TransactionsPresentation` (query, filters are part of `NativeTransactionQuery`, `isSearchPresented`, `selecting`, `selected`). `TransactionsRoot` and `NativeOverviewScreen` bind to them with `@Bindable`. Both start at their defaults in `init(space:)`, so a relaunch and the `mount()` replacement of the state keep the design D3 reset. `NativeOverviewScreen` keeps `now`, `snapshot`, `failed` and the sheet flags as view state: they are derived or transient.

Alternative: one `@Observable` object per destination injected by `DestinationStack`. Rejected for now: two fields on `ShellState` are enough for the current roots; a later destination with more state can introduce its own object.

### 5. Ask AI cancellation

`AskAIPage.onDisappear { session?.cancel() }` is replaced by cancellation when `.analytics(.askAI)` leaves `shell.path(for: .analytics)` (an `onChange` of the Analytics path) and on scene phase as today. A pushed history run no longer cancels the generation. Tab changes also no longer cancel it; the audit lists this as a product question, and the design doc rule "cancel obsolete queries" refers to scope changes, not tab changes.

### 6. Test boundaries

- Package tests (`Tests/VeyrandiShellTests`): route destination and Codable round trip for every new case; `open` on an Overview route selects Overview and pushes once; focus return with origin and route; presentation state defaults and survival across `selection` changes; `NativeOverviewSnapshotSession` publish and clear.
- UI tests (`UITests`): the host build gate allows two concurrent heavy builds and other sessions hold both for long stretches, so the UI reds are batched: every red test is written first, one pre-migration run records the reds, the migration lands as a whole, and one run records the greens. Scenarios whose behavior already holds with untyped links (budget detail after a tab change, account from the Overview positions page) are regression checks without a red. Budget detail survives a tab change; Overview day records page survives a background and foreground cycle (`XCUIDevice.shared.press(.home)` then activate); trip detail stays after closing the trip; category records page keeps its category after an edit; Overview month survives rotation on the dedicated iPad; Transactions query survives a tab change; Settings from the space menu returns focus to the menu.
- Snapshot lane: no image changes expected; run the comparison to prove it.

## Risks / Trade-offs

- [Mixed typed and untyped pushes during a partial migration can push a typed route on top of an untyped page] → Migrate one root per task group and run that root's UI tests before the next; do not leave an untyped push inside a migrated root.
- [`FinancialDate` gains `Codable` in Core] → Synthesized only; `./tools/check.sh` package tests cover the round trip; no stored format uses it yet.
- [The holder publishes `nil` on month change while a page is pushed] → Cannot happen: the month picker is on the root, and a pushed page pops before the root is interactive. The page still handles `nil` with the recovery state for safety.
- [Routes that carry a `root` can be constructed with a root that does not match the page's natural destination] → `ShellRoute.destination` returns the carried root, as the existing account and event cases do; `setPath` filters by it; package tests cover each case.
- [`ShellState` grows past the 200-line type limit] → Move presentation state into `ShellState+Presentation.swift` extensions with stored properties in the main type only.
- [UI test for background and foreground is timing sensitive] → Use the existing `waitForShellWindow` and `shellTimeout` helpers; assert the page identifier with `waitForExistence`.

## Open Questions

None that change the specs or the tasks. Whether tab changes should cancel an Ask AI run remains a product question recorded in the audit; this change stops cancelling on tab change, and a later product decision can reintroduce it on `selection`.
