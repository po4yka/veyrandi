# Design

## Context

See proposal.md for motivation. 26 of the 28 findings are confirmed. F638 and F634 are uncertain: each starts from a test and is fixed only if the test reproduces. Report code is pure Core code: immutable, `Sendable`, no store or network. The pre-release policy applies: no migration, legacy decoder or compatibility shim; every call site changes in the same commit.

Public test boundaries:
- `FinancialReportEngine.calculate` and `compare`, `FinancialReport.grouped`, `drillDown` and `FinancialLedgerRead.component` in `Tests/VeyrandiCoreTests/FinancialCalculations/`. Existing fixtures in `FinancialReportBoundaryTests`, `ContextReportTests` and `LifeCalculationFixture` are reused.
- `VeyrandiTypography` in `Tests/VeyrandiTypographyTests`. One internal registration function is tested through `@testable import VeyrandiUI`, as `FXConversionTests` already does for Core.
- The `project.yml` and `AppIdentity.swift` pair in a Python test in `tools/tests/`, which `./tools/check.sh` runs.
- `UITests/`, `E2ETests/` and `SnapshotTests/` are compiled by the unsigned build only. This change does not run them; the evidence records that.

## Goals / Non-Goals

- Goal: deterministic, correctly ordered and honest report output, query-scoped validation, linear cost, and tests for the stated formulas.
- Non-goal: a quantization boundary for report totals, new report features, or a UI consumer of reports.
- Non-goal: removing `AppIdentity.bundleIdentifier`. It is kept and tied to `project.yml`.

## Decisions

### Order (F680, F611, F806, F631)

`calculate` sorts events by the tuple (selected date, financial date, recording instant, event id), where the selected date is `dates.day(for: dateBasis)` and an undated event sorts by financial date. `accountShares` returns an array sorted by account id instead of a `Dictionary`, and `makeRows` maps over that array. Group keys get one comparator per kind: `FinancialDate` order for day, currency code for currency, `ComponentPurpose.allCases` index for purpose, and id string for the reference kinds with the absent key first. Alternative: sort `String(describing:)`, which is the defect. Test boundary: `calculate` and `grouped`. Alternative for F631 is to collect all errors; rejected because one stable error is enough and cheaper. F631 is resolved by iterating validation targets sorted by event id.

### Totals and coverage (F632, G-reporting-ui-app-2, F805)

`averageDailySpending` becomes `ExactQuantity?`. The divisor is the days from the period start through `min(end, cutoff)`; when that is less than one day the value is nil. This is a conservative choice: it never invents a rate for a period that has not started. The alternative, dividing by the full period, understates the average.

`savingsRate` and `relativeChange` were gated on the whole gap list. The gap list is a coverage record and stays unchanged. A new stored `FinancialReport.flowTotalsComplete` is computed in `include`: it is false when a row flagged income, expense or refund has no value, or when an undated event would contribute a flagged row. `savingsRate` needs `flowTotalsComplete`. `compare` needs both reports complete and neither period past the cutoff (`report-future-period`), because a relative change from a partial current period to a full previous period is not meaningful. The future-period gap does not block `savingsRate`: income and spending cover the same elapsed days, so the ratio is still known. The unrelated cash-rate gap only marks the cash fields, which the row already does.

### Comparison (F616, G-reporting-ui-app-7)

`compare` requires `previous.end < current.start`. The docs and the spec say "aligned periods"; unequal lengths stay allowed because month-to-month comparison is normal, and `sameDuration` reports the difference. Gap ids are prefixed `previous:` and `current:` in the result, so a consumer that reads only the comparison knows the side. Alternative: expose two gap arrays; rejected because the result type already owns one gap list.

### Group coverage and drill-down (F627, F615)

`FinancialReportGroup` gains `unknownValueRows` and `unknownCashRows` (row counts). Totals keep skipping unknown rows, as the engine does, and the counts tell the caller the total is not complete. Alternative: optional totals; rejected because it makes every consumer unwrap values that are usually known. `drillDown` becomes an ordered `[FinancialReportSource]`. A source has the event, component, optional split, the original amount (split amount or component amount) and `share`, the sum of the row shares of that component and split (account shares multiply to the context factor, so the sum is the selected fraction). The selected amount is `original * share`. The old whole-component set is removed.

### Exact total limit (G-reporting-ui-app-1)

The review suggests quantizing report totals. That is a rounding decision for money, and `docs/numerical-contracts.md` allows only one explicit quantization boundary per result. Conservative choice: keep exact totals, fail closed with the existing typed error, and document the real limit: the 100000-event read bound is not the practical bound for rows that carry distinct split, account-share or context-share denominators. A characterization test pins the typed failure and the absence of a partial report. If the reproducer needs more than a few seconds, the test uses the smallest row count that overflows and the evidence records the count. Recommendation for later: a product decision on per-currency decimal accumulation with a retained residual.

### Association validation (G-reporting-ui-app-3, F634)

Validation keeps the global checks that are cheap integrity checks (unique ids, report space). Existence checks of context, event, component and split targets run only for links of selected tags and selected contexts. This is the verifier's fix. It is less strict for unselected links, which the query cannot use; the write path owns global integrity. For F634 the test selects a trashed context and a trashed tag first. If both are accepted today, validation rejects a selected tag or context whose `metadata.state` has no financial effect with `invalidState("trashed report selection")`. This follows the existing `future actual` fail-closed pattern: an unusable selection is an error, not an empty report. A context link in a non-effective state is ignored, as `matches` already does.

### Per-currency apportionment (F721)

The base is the sum of event component amounts in the currency of the share, whatever the purpose; the spec states this. `factor` takes the component, and returns: one for a full reference; selected share total divided by the base for the component's currency when a share exists in that currency; zero otherwise. Cash amounts and values use the factor of the component. A currency without a share gets zero, not the factor of another currency, so no money is invented. `validate` checks each (event, currency) cap and iterates events by id for a stable error (F631). Alternative: validate per component; rejected because shares are event-level amounts.

### Indexes and cost (F478, F630, G-reporting-ui-app-5)

A private `ReportIndex` is built once in `calculate` and passed through `ReportRowSelection`, `ReportCashFlow` and the validation helpers. It holds: event id set, component and split id sets, tag links grouped by target, effective context links grouped by event target, a category parent map, and unit id to account. The task checks cancellation once per event. `FinancialLedgerRead` stores one private lookup from component id to the first effective event, built in `init`; its `Hashable` and `Equatable` stay based on `context` and `ledger` only, so the extra storage does not change equality. First-wins keeps the present behavior for repeated ids. The scale test uses 20000 events with a time limit; the red evidence is the measured time before the change, because a quadratic pass is slow but not an assertion failure.

### Typography (F774, F740)

Registration becomes `register(names:in:)`, which returns the set of available faces. It does not short-circuit, and `kCTFontManagerErrorAlreadyRegistered` counts as available. The resource bundle is found without `Bundle.module`: the nested `Veyrandi_VeyrandiUI.bundle` in `Bundle.main.resourceURL`, then the bundle of a token class in the module. A missing bundle gives an empty set and the system font. Alternative: keep `Bundle.module` and accept the trap; rejected because widgets and extensions may render display styles.

### Identity and project metadata (G-reporting-ui-app-10, F821, F624)

`AppIdentityTests` compares constants with the same literals, so it is removed. `tools/tests/test_app_identity.py` reads `AppIdentity.swift` by regex and `project.yml` by line match for `PRODUCT_BUNDLE_IDENTIFIER`, `INFOPLIST_KEY_CFBundleDisplayName` and `PRODUCT_NAME`, and fails on a difference. A regular expression is sanity-checked against the real files in the test setup. The category changes to `public.app-category.finance`, then `xcodegen generate` refreshes the project. `HomeView` strings use `Text("…", bundle: .module)` with a populated `Localizable.xcstrings` (en, ru) and `defaultLocalization: "en"` in `Package.swift`. Risk: the main checkout has uncommitted summary card work that also adds a catalog and edits `Package.swift` and the typography file; the merge of this change into that work needs a manual check.

### Shell tests (F625, F638)

`HomeView` gets `accessibilityIdentifier("home.title")` and `("home.description")`. `LaunchTests` and `AppLifecycleTests` query by identifier and wait with the bounded timeout. The navigation title query stays by name because the system owns that element. The review also names missing state across relaunch; the shell has no state yet, so there is nothing to assert, and this is recorded. The OCR check sorts observations by `boundingBox` (top to bottom, then left to right), joins them, collapses whitespace and checks the title. Because Vision order is not guaranteed, F638 is uncertain: the plan is a unit test of the new sorting helper with shuffled fake observations; if it cannot be isolated, the change stays a hardening only and the evidence says so.

### Typography main spec (F623)

`use-geist-for-display-type` has all tasks checked. It is archived with `./tools/openspec.sh archive use-geist-for-display-type --yes`, which syncs its delta into `openspec/specs/typography/spec.md`. This change then adds its own requirement; the two deltas touch different requirement names.
