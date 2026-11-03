# Proposal

## Why

Ask AI answers only three balance questions. The AI implementation plan
(`docs/ai/implementation-plan.md`, step 1) starts AI help with one
period-spending question: an exact aggregate, evidence links, an ordinary
report alternative, and output validation. F-161, F-164, and F-165 describe
the scope, the retrieval, and the evidence rules.

## What Changes

- Ask AI gets the question "Spending this month". The app compares net spending
  of the selected accounts from the first day of the cutoff month through the
  cutoff with the same days of the previous month, per category.
- The finance core calculates every amount. The model receives only fact
  identifiers, change kinds (up, down, unchanged), and change ranks, never
  names or amounts. It selects the categories that explain the change: drivers
  (up) and offsets (down), at most five each.
- The app validates the selection, then writes the explanation from exact
  values: the total, the change, and each selected category with its amount,
  its change, and its records. "All categories" shows the full report without
  the model.
- The run scope names the activity domain, and the evidence has a snapshot of
  the spending totals. Accounts in more than one currency give "Choose accounts
  in one currency".
- History keeps the spending facts with the result. A source change after the
  review gives the stale-review failure, like the balance questions.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `ledger-models`: adds the spending explanation of Ask AI.

## Impact

Changes the stored format of Ask AI history directly (no migration, per the
unpublished-app rule). No new dependency. Cloud routes send identifiers and
kinds only, as the balance questions do.
