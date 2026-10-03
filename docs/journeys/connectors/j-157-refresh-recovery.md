# J-157 — Recover an expired or interrupted connection

Status: Planned.

## Goal and linked features

Freshness reports actual persisted progress while previous history stays available. Features: F-068, F-091, F-246, F-248.

## Preconditions

A previously connected source has stale, partial or failed refresh state.

## Main path

1. Inspect per-dataset age, covered range and failure.
2. Choose retry, reconnect or rescan under declared limits.
3. Serialize refreshed credentials and reject stale runs.
4. Inspect recovered gaps and current records before declaring success.

## Result

Freshness reports actual persisted progress while previous history stays available.

## Recovery and alternatives

Provider outage, revoked access, unsupported schema or offline state retains a safe recovery path without an endless retry loop.

## Decisions

Choose the exact adapter, supported fields, account/range scope, and source-specific acceptance evidence. See [implementation tasks](../../connectors/implementation-plan.md).
