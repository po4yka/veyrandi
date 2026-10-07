# Fix root mockup design P1 defects

## Why

The design audit found that Planning does not explain its budget scope and uses
different expenses from the actual ledger. The Cash flow income markers cannot
show the magnitude of income. Both prevent accurate reading of the prototype.

## What Changes

- Define the existing expense-limit budget as September actual expenses in
  Groceries, Eating out, and Transport across all accounts. Derive it from the
  actual ledger and expose included records and excluded categories.
- Show income and expense columns on a shared zero-based scale, a fixed selection
  readout with exact values, and a weekly list with source-record routes.
- Preserve hidden values, review-state restoration, and offline previews. Update
  tests, notes, and handoff. Commit each audit finding separately on main.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None. This artifact applies the accepted budget and chart rules in DESIGN.md and
the domain model. It changes no production or workflow contract; skip_specs applies.

## Impact

Only the root HTML artifact, its regression tests and handoff, and this change.
No Swift behavior, provider, database, dependency, or accepted owner rule changes.
Preserve concurrent DESIGN.md and widgets.html edits. Preserve the actual ledger.
