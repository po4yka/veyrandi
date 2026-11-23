# Proposal

## Why

The top of each root has too many bands and three left edges: the title, the space-name Menu with the period stepper on its trailing side, the example banner, and the summary. The space shows two times (the avatar and the Menu), the Menu has one item, and the period name is not a control. The owner reviewed SwiftUI prototypes on 2026-11-23 and selected the plain type period row.

## What Changes

- **BREAKING** Remove the space-name Menu from the scroll header of every root. The avatar in the navigation bar is the one place that shows the space. With one space it opens Settings; with more than one space it opens the space menu with the list of spaces and Settings. This replaces the owner decision of 2026-10-16.
- **BREAKING** Replace the period stepper on Overview, Transactions, and Analytics with a period row directly below the large title. The selected period is the first word, in bold, on the leading edge of the title. The earlier periods follow it toward the trailing edge.
- A drag along the row selects a period. A tap on an earlier period selects it. A tap on the selected period opens a period menu with the current period and, for months, each month by year.
- Each earlier period shows its net result in the reporting currency as a caption when that result is complete. The row draws no light, glow, or colored mark.
- The collapsed navigation bar shows the selected period as its subtitle in place of the plain space name.
- Replace the Transactions summary with one tile for each currency: the net result first, then income and expense.
- Record the owner decisions of 2026-11-23 in the design documents and remove the prototype file.

Capital and Planning keep no period control. They lose the space-name Menu and get no header row.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `app-shell`: the active space is shown by the avatar only; the space menu moves to the avatar and shows only with more than one space; the root toolbar no longer depends on a space-name Menu; the root period stepper becomes the root period row; Transactions gets the per-currency summary tiles.

## Impact

- Code: `Sources/VeyrandiUI/Chrome` (`RootChrome`, `RootToolbar`, `SpaceMenu`, `NativeRootPeriodStepper`), `Sources/VeyrandiUI/Destinations` (`TransactionsRoot`, `NativeTransactionsMonthStepper`), `Sources/VeyrandiUI/Overview/NativeOverviewScreen.swift`, `Sources/VeyrandiUI/Analytics/NativeAnalyticsLead.swift`, `Sources/VeyrandiUI/Finance/NativeTransactionSummary.swift`, and the String Catalog.
- Data: a read of the net result of each period inside the data bounds, converted to the reporting currency. No stored format changes.
- Tests: the shell UI tests that find the space-name Menu or the stepper buttons (`ShellRootHeaderTestSupport`, `ShellSpaceContextTests`, `ShellToolbarTests`, `NativeTransactionsTests`, and the others that use those identifiers) and the root snapshots.
- Documents: `docs/design/spec/03-information-architecture.md`, `docs/design/decision-log.md`, and `DESIGN.md` section 1 where it names the period control.
- Other changes: `extend-surface-layers` plans a glass capsule for the space name in stage 2. That plan has no subject after this change and needs an update there.
- No new dependency.
