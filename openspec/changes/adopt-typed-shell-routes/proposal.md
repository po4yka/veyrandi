# Proposal

## Why

The shell models each destination stack as typed routes, but about 35 pages inside those stacks are pushed with view-destination links or `isPresented` destinations that the shell state cannot see. Pages whose link depends on recalculated Overview data pop or change subject after a return to the foreground or an edit, the "already on top" and focus-return guards reason about an empty stack while a page is up, and per-tab presentation state lives only in view state. The 2026-10-17 audit records this as findings N1 to N5, N10 and N23.

## What Changes

- Every page pushed inside a destination stack becomes a typed route that carries identifiers and scope only: budgets, goals, subscriptions, debts, investment holdings, the account list, trips, the work insight, the analysis history run, and every Overview drill-down (cash flow detail, flow list, day list, day records, category records, income and expense records, categories, upcoming payments, net worth history, positions, unavailable values).
- Overview drill-down pages read the current Overview result through a shared main-actor holder that the Overview root publishes. A page stays pushed while the root recalculates the same month and shows a recovery state when its subject is no longer present. The day selection and the category identity no longer gate or retarget a pushed page.
- The "Review unavailable values" page owns its "Currency and rates" sheet.
- Accessibility focus after a sheet returns to the control that presented the sheet, including a control on a pushed page or in the root header, and only when that page is still on top.
- The Overview month and the Transactions query, filters, search presentation and selection move into per-destination presentation state owned by the shell, so a container rebuild on a size-class change keeps them. Editor sheet routes stay view state because their drafts are owned by sessions.
- `FinancialDate` and `FinancialDateRange` become `Codable` so routes can carry a day and a period.
- **BREAKING**: `ShellRoute` gains cases, `ShellState.present` takes an origin, and `ShellSheetFocusReturn` gains an origin and a route. No compatibility path is kept (pre-release policy).

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `app-shell`: independent navigation stacks include every pushed page; Overview drill-downs survive recalculation; focus return targets the presenting control; per-destination presentation state survives a container rebuild. The `app-shell` addition in `add-app-navigation-shell` is not yet consolidated under `openspec/specs/`; consolidate it before this change's MODIFIED requirements, as `fix-native-root-header-composition` already requires.

## Impact

`Sources/VeyrandiUI/Shell` (routes, state, route view), `Chrome/SheetFocusReturn.swift`, `Destinations/PlanningRoot.swift`, `Destinations/CapitalRoot.swift`, `Destinations/TransactionsRoot.swift`, `Destinations/AskAIPage.swift`, `Analysis/NativeAnalysisHistory.swift`, every file under `Overview/` and `OverviewContent/` that pushes a page, `Finance/NativeAccountList.swift`, `App/NativeAppView.swift` (one new environment holder), `VeyrandiCore` `FinancialDate.swift` (Codable). Tests: `Tests/VeyrandiShellTests` (route model, focus return, presentation state), `UITests/ShellNavigationTests.swift`, `UITests/ShellIPadTests.swift`, `UITests/NativeOverviewTests.swift`. No financial rule, persistence schema, network, permission or dependency changes.
