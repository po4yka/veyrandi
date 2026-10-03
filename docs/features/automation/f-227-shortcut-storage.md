# F-227 — Shortcuts storage and workflow checkpoints

Status: Planned.

## Purpose

Reuse minimal workflow state without turning system storage into the financial database.

## Scope

- On iOS 27, consider per-shortcut or global persistent storage for chosen defaults, bounded checkpoints, and recent result references.
- Resolve stored entities on each use; keep consent, credentials, actual ledger, and authoritative replay tracking in the app.
- Disclose sharing/sync of stored values and avoid raw financial history, documents, API keys, and authorization tokens.
- Provide user-managed reset and stale-state recovery. Store a checkpoint only after the action's confirmed result, not before an uncertain save.

## Acceptance

- A missing checkpoint does not silently backfill or create repeated confirmed records.
- Simultaneous or replayed workflows remain safe through app-side operation handling; system storage is not a lock or atomic ledger.

## Dependencies and decisions

Uses F-072–F-076, F-222–F-224, F-228. Store only minimal opaque references and workflow checkpoints; financial records use app storage and mandatory encrypted sync under [security and recovery](../../architecture/security-and-recovery.md). Resolve current access on every reuse and remove invalid references. Supported system storage and cleanup need runtime evidence. See [automation contracts](../../automation/action-contracts.md) and [platform eligibility](../../automation/platform-capabilities.md).
