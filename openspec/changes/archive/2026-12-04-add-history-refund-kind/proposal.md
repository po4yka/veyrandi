## Why

In the end-to-end run of 2026-12-04, Claude Code staged the statement line "REFUND BOOKSHOP AURORA +21.00" as income, because a history row has only the kinds expense, income, and transfer. Analytics counts income apart from spending, so the refund did not reduce the spending of its category. The ledger already has a refund record: money in, an expense category, and an optional link to its purchase. Owner decision (2026-12-04): a history row gets the kind refund, and approval adds an unlinked refund record.

## What Changes

- A history row accepts the kind `refund`. The schema of `history_stage` lists it.
- Approval adds a refund row as a record with one refund component: a positive movement into the account and, when the row has a category, a split in an expense category. The record has no link to a purchase.
- A refund row counts as money in for the balance check, and as an expense-side row for planned categories, category validation, and duplicate matching.
- The Mac review offers expense categories for a refund row.
- The history import skill tells the agent to stage a returned payment for a purchase as a refund.

## Capabilities

### New Capabilities
None.

### Modified Capabilities
- `agent-history-import`: a row can be a refund, and approval adds it as an unlinked refund record.

## Impact

`NativeHistorySchemas`, `NativeHistoryRowCheck`, `NativeHistorySheet`, `NativeHistoryCheck`, `NativeHistoryImportReview`, `NativeHistoryGuidance` in VeyrandiPersistence; the import row purpose in `VeyrandiApplication/Import`; package tests in `Tests/VeyrandiPersistenceTests/Agent/`. No stored format change: a staged row keeps its kind as a string. A link from an imported refund to its purchase is out of scope.
