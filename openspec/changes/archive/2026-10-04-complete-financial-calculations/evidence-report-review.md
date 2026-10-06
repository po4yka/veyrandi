> Naming notice (2026-10-06): Product names, paths, and command examples
> below use the current Veyrandi identity. These are normalized historical
> examples, not new command runs. Recorded dates and outcomes are unchanged.
> The original text is retained in `.local-output/veyrandi-rename/originals/`.

# Report integration review evidence

Scope: `Domain/Reporting/*.swift`, `FinancialReport*Tests.swift`,
`ContextReportTests.swift`, and the three assigned calculation documents.
Other workers share the checkout. This slice makes no Git change and runs no
repository-wide or Simulator gate. All fixtures contain synthetic local data.

## Public contracts and scenarios

- A future financial actual cannot enter an as-of report through an earlier
  bank date. A future actual with no bank date cannot create a missing-date gap.
- A report retains the full typed `FinancialReportRead`; period comparison retains
  both result contexts, including different as-of FX observations.
- `FinancialLedgerRead` captures account, unit, opening, category, counterparty,
  event, component, movement and split revisions. Canonical fields retain opening
  `date`/`amount`, event `financialDate`, and component/movement/split `amount`.
- The component resolver defaults to excluding future actuals. Explicit
  `includeFuture` supports global allocation-cap validation without changing
  inclusion in as-of totals. Scope and effective event checks still apply.
- Economic income/expense/refund values keep the existing component account-share
  semantics. Cash amounts use actual signed native movements instead.
- Cash is scaled by split amount/component amount and context factor once.
  Balanced principal cash -40/card +40 has global net cash zero, gross inflow 40
  and gross outflow 40. A cash-only report has net cash -40 and no new expense.
- Accepted direct/inverse event FX supplies economic account weights. Native cash
  reporting uses the report context independently. Missing reporting FX keeps
  rows and a coverage gap; it does not become zero known cash.
- Groups sum the same row cash and consumption amounts. Complete reports retain
  exact quantities; totals of partial reports are known subtotals only.

The ledger aggregate constructor already requires child financial-effect state
to match the event. Archive retains financial effect; trash removes it. No
compatibility fallback or migration is added.

## Isolated TDD lane

The existing ignored mirror at `.local-output/analytics-tdd/veyrandi` was created
from `git archive HEAD`. This slice overlaid only Reporting, shared Calculation,
the two parent Ledger validation files and necessary fixture/model files. Tests
were compiled with warnings as errors. Other workers' unfinished calculation
implementations did not enter this lane. This is focused evidence, not the final
combined repository gate.

Each command below ran with output redirected to the named ignored log.

| Command/filter | Observed result | Log in `.local-output/analytics-tdd/` |
| --- | --- | --- |
| `swift test --package-path .local-output/analytics-tdd/veyrandi -Xswiftc -warnings-as-errors --filter FinancialReportCutoffTests` | RED: 2 tests failed, 3 assertion issues | `report-cutoff-red.log` |
| Same cutoff command after the financial-date guard | GREEN: 2 tests passed | `report-cutoff-green.log` |
| `swift test --package-path .local-output/analytics-tdd/veyrandi -Xswiftc -warnings-as-errors --filter FinancialReportCashFlowTests` | RED: 1 test failed, 4 assertion issues | `report-cash-red.log` |
| CashFlow, Cutoff, base report and context filters below | GREEN: 6 tests in 4 suites | `report-cash-green.log` |
| Same package/flags, filter `FinancialReportEvidenceTests` | RED: capture test failed with 4 missing-revision issues; comparison context test passed | `report-evidence-red.log` |
| Filter adding Evidence tests to the previous green set | GREEN: 8 tests in 5 suites | `report-evidence-green.log` |
| Same package/flags, filter `FinancialReportExchangeTests` | RED: valid foreign transfer threw `currencyMismatch` | `report-exchange-red.log` |
| Final combined command below | GREEN: 15 tests in 7 suites | `report-final-focused.log` |

Exact combined green commands:

```sh
swift test --package-path .local-output/analytics-tdd/veyrandi -Xswiftc -warnings-as-errors --filter 'FinancialReportCashFlowTests|FinancialReportCutoffTests|FinancialReportTests|ContextReportTests'
swift test --package-path .local-output/analytics-tdd/veyrandi -Xswiftc -warnings-as-errors --filter 'FinancialReportEvidenceTests|FinancialReportCashFlowTests|FinancialReportCutoffTests|FinancialReportTests|ContextReportTests'
swift test --package-path .local-output/analytics-tdd/veyrandi -Xswiftc -warnings-as-errors --filter 'FinancialReport.*Tests|ContextReportTests'
```

The cash RED compiled after declaration of the public optional cash fields;
their calculation had not yet been supplied. Assertions observed unavailable row
cash and missing total cash against a valid accepted principal event. The green
implementation supplies signed movement arithmetic; no stub remains.

A generic capture helper first caused a compiler error because `DomainEntity`
is a marker protocol without `id`/`metadata` members. This was corrected with
explicit typed ID and metadata arguments. That compiler failure is not counted
as a behavioral RED.

## Named behavior coverage

New tests:

- `anEarlierBookingDateCannotIncludeAFutureActual`
- `aFutureActualWithoutBookingDateCannotAddAGap`
- `balancedPrincipalHasCashSidesWithoutConsumption`
- `ledgerCaptureRetainsAccountUnitOpeningAndMovementRevisions`
- `comparisonRetainsDifferentAsOfExchangeContexts`
- `acceptedInverseDefinesSharesWhileMissingReportingFXStaysUnknown`
- `splitAndContextFactorsScaleNativeCashOnce`

The final lane also ran existing selected rows/totals, category descendant splits,
missing bank date, unselected missing date, unavailable FX, zero prior comparison,
overlapping context views and context-cap scenarios. The retained opening amount
and date, catalog counterparty/category and split references were checked.

## Formatting and documentation checks

After source/test freeze, both commands exited zero over eight Reporting files
and seven owned test files:

```sh
swiftlint lint --strict --quiet --no-cache Sources/VeyrandiCore/Domain/Reporting/*.swift Tests/VeyrandiCoreTests/FinancialCalculations/FinancialReport*.swift Tests/VeyrandiCoreTests/FinancialCalculations/ContextReportTests.swift
xcrun swift-format lint --strict Sources/VeyrandiCore/Domain/Reporting/*.swift Tests/VeyrandiCoreTests/FinancialCalculations/FinancialReport*.swift Tests/VeyrandiCoreTests/FinancialCalculations/ContextReportTests.swift
```

Log: `.local-output/analytics-tdd/report-owned-lint.log`. One missing collection
trailing comma was corrected before the final zero exit.

Documentation changes need no new behavior RED. They describe the implemented
public boundaries and retain linked runtime evidence. Scoped document checks
cover whitespace, code fences, final newlines and existing local link targets.
The parent owns final OpenSpec validation and combined repository/Apple gates.

## Retained limits and assumptions

The report input permits 100000 events, tag links and context links per collection;
the common captured-input ceiling can bind first. Exact arithmetic can still
throw a representational error. Missing selected date/FX and future requested
periods remain explicit gaps. No missing amount is interpreted as parity.

Cash inflow/outflow here describe selected account movements, including credit
account sides. They are not another definition of consumed expense or liquid
funding. FX valuation of a foreign cash side can differ from accepted transaction
conversion; the report retains both sources of evidence. Each period comparison
retains its own conversion context instead of assuming one shared historical rate.

No UI, database adapter, export, provider retrieval, payment execution or source
activation was added by this slice.
