# F-024 — File import review and commit

Status: Planned.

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

Depends on mapping, duplicate review, storage, and accounts. Decide recovery, large-file handling, and atomic versus partial commit. Preserve source records and accepted rates.
