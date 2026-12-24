# F-024 — File import review and commit

Status: In the app.

## Purpose

Accept a checked import with clear outcomes. Show duplicates, new entities, balances, and failed rows before data enters the ledger.

## Scope

- Preview valid rows, failed rows, new entities, and predicted account effects.
- Compare possible duplicates with existing records using paired evidence.
- Allow duplicate exclusions or an explicit decision to retain separate purchases.
- Import only a selected valid subset when partial import is requested.
- Provide a result summary and a defined way to remove the new import batch.

## Acceptance

- Accepting a preview creates exactly the selected valid records and reports excluded and failed row counts.
- Reopening or retrying the same operation does not silently duplicate its completed records.
- Cancellation creates nothing; a failed commit reports any persisted subset and preserves enough information to reconcile it.

## Dependencies and decisions

Reviewed valid-row selection is explicit and commits atomically. A disclosed large-file chunk policy has atomic chunks and durable accepted/failed/unattempted row outcomes. Repeating accepted rows reuses results. Preserve recoverable drafts, source identity and accepted rates. Parser/file limits require adapter evidence. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
