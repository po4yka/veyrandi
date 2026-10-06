> Naming notice (2026-10-06): Product names, paths, and command examples
> below use the current Veyrandi identity. These are normalized historical
> examples, not new command runs. Recorded dates and outcomes are unchanged.
> The original text is retained in `.local-output/veyrandi-rename/originals/`.

# Linked lifecycle regression evidence

## Scope

`FinancialLinkedLifecycleTests` tests `FinancialEngineRead.validatePlanning`
against immutable proposed ledger values. These are regression integration tests
for boundaries already implemented by the parent. No test-first red is claimed.
This supplement changes only tests and this evidence file.

## Scenarios

- A payable obligation 100 is covered by an accepted expense 100. Calendar
  remaining is zero and received cash is 900 from opening cash 1000. Correcting
  the same event/component identity to expense 50 rejects the unchanged coverage
  100 at the actual-side cap. The original ledger evaluation still has cash 900.
- Whole-event trash plus explicitly reviewed trashed coverage returns unpaid need
  100 and received, unassigned cash 1000. Restoration before expiry plus explicitly
  reviewed active coverage returns unpaid need zero and cash 900. Event component
  and movement identities remain the same and event lifecycle returns to active.
- A planning read captured before a ledger command fails against the changed
  ledger basis. A changed ledger/planning read also fails when the caller supplies
  the earlier current-read basis.

The fixtures are synthetic and isolated. The tests construct reviewed coverage
states; they do not claim that ledger trash or restoration automatically changes
planning records, provides user consent, saves a persistent transaction or proves
adapter read isolation.

## Observed checks

The isolated copy under `.local-output/calendar-tdd/veyrandi` was overlaid with
the current Core source, the shared `FinancialEngineFixture` test type and the
owned linked-lifecycle test file. It was used to avoid temporary edits by other
workers in the shared checkout.

```sh
swift test --package-path .local-output/calendar-tdd/veyrandi --filter FinancialLinkedLifecycleTests
swiftlint lint --strict --quiet Tests/VeyrandiCoreTests/FinancialEngines/FinancialLinkedLifecycleTests.swift
swift-format lint --strict Tests/VeyrandiCoreTests/FinancialEngines/FinancialLinkedLifecycleTests.swift
```

All 3 tests passed. Strict SwiftLint and swift-format passed. The final test log is
`/tmp/veyrandi-linked-lifecycle-final.log`. Parent evidence owns the final repository
and Simulator gates after all workers freeze.
