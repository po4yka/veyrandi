# Proposal

## Why

A code review of the reporting, app shell and UI test area produced 28 verified findings (26 confirmed, 2 uncertain). The report engine returns rows in a random order, sorts day groups as text, reports an unknown group total as a known zero, divides the daily average by days that have not happened, and blocks the savings rate for gaps that do not affect it. Report validation fails whole reports for links the query never uses and for mixed-currency events, and its cost grows with the square of the input. The app shell has unchecked copies of the bundle identity, a non-trapping font fallback that can trap, and tests with weak waits and no identifiers. Several report formulas have no test.

## What Changes

- Make report row order and group order deterministic and defined: events sort by selected date, financial date, recording time and id; account shares sort by account id; day groups sort by date, other groups by a defined key. (F680, F611, F806, F631)
- Report `averageDailySpending` over the elapsed days of the period, and as nil when no day has elapsed. **BREAKING**: `FinancialReportTotals.averageDailySpending` becomes optional. (F632)
- Gate `savingsRate` and `relativeChange` only on gaps that change income, expense or refund values, and on a period still in progress for `relativeChange`. Cash-rate gaps and gaps for other rows no longer block them. Add `FinancialReport.flowTotalsComplete`. (G-reporting-ui-app-2)
- Reject a comparison whose periods are swapped or overlap, and prefix merged comparison gap ids with `previous:` and `current:`. (F616, G-reporting-ui-app-7)
- Add per-group coverage counts so an unknown group total is not shown as a complete zero. **BREAKING**: `FinancialReportGroup` gains `unknownValueRows` and `unknownCashRows`. (F627)
- **BREAKING**: replace `FinancialReport.drillDown` (whole components) with `FinancialReportSource` entries that keep the split and the selected share. (F615)
- Apportion context shares per currency: sum only components in the share's currency, scale each component by its own currency factor, and no longer throw on a mixed-currency event. (F721)
- Validate only the tag and context associations the query selects, and reject a selected trashed tag or context. (G-reporting-ui-app-3, F634)
- Build lookup indexes once per read for component, tag, context, category and unit lookups, and add a cancellation point. (F478, F630, G-reporting-ui-app-5)
- Keep exact report totals and document that a report whose exact sum exceeds the 4096-digit rational bound fails closed with `outOfRange("rational representation")`. (G-reporting-ui-app-1)
- Register every bundled font face without short-circuit, treat an already registered face as success, and look up the resource bundle without a trap. (F774, F740)
- Replace the tautological identity test with a tool test that compares `AppIdentity` with `project.yml`; set the finance app category; resolve shell strings from the package catalog. (G-reporting-ui-app-10, F821, F624)
- Add accessibility identifiers and bounded waits to the shell UI tests, and make the OCR check independent of observation order. (F625, F638)
- Archive `use-geist-for-display-type` so the main typography spec matches the code. (F623)
- Add the missing report tests: totals, savings rate, 100 to 120 comparison, each grouping, selection variants and date bases. (F805, F621, F784)

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `capital-life-models`: ADDED requirements for report row and group order, elapsed-day averages, rate coverage, comparison alignment and gap sides, group coverage, drill-down sources, query-scoped association validation, trashed selections, per-currency context apportionment, bounded report cost and the exact-total limit.
- `typography`: ADDED requirement for resilient font registration. The main requirement text is synced by archiving `use-geist-for-display-type`, not by this change.
- `development-workflow`: ADDED requirements for project metadata that matches the product identity and for shell strings that resolve from the package catalog.
- `test-validation`: ADDED requirements for identifier-based, bounded shell assertions and for order-independent text recognition.

## Impact

Sources in `Sources/VeyrandiCore/Domain/Reporting/`, `Sources/VeyrandiUI/` and `Sources/VeyrandiCore/AppIdentity.swift`; `project.yml` and the regenerated Xcode project; tests in `Tests/VeyrandiCoreTests/FinancialCalculations/`, `Tests/VeyrandiTypographyTests/`, `tools/tests/`, `UITests/`, `E2ETests/` and `SnapshotTests/`. Docs: `docs/remaining-financial-calculations.md`. `FinancialLedgerRead.component` keeps its signature; the bill and business engines gain its faster lookup without a source change. No new production dependency, migration or compatibility path. The app is unpublished, so the breaking API changes update every call site directly.

Not changed here: a quantization boundary for report totals (product rounding decision, see design) and an `AppIdentity` removal. The `use-geist-for-display-type` archive touches the same typography spec that the in-progress summary card work in the main checkout edits; merge that work after this change.
