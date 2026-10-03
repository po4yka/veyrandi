# F-249 — Connector pause, revocation and data retention

Status: Planned.

## Purpose

Stop financial access and explain what happens to credentials, drafts and accepted records.

## Scope

- Separate pause, selected-account unlink, whole-connection disconnect, credential removal and record deletion.
- Invalidate current run generation so queued or late responses cannot continue a stopped connection.
- Attempt documented remote revocation and show confirmed, unsupported, failed or unknown outcomes.
- Declare retained ledger records, queued drafts, source evidence and diagnostics; deletion needs separate scope.

## Acceptance

- Disconnect stops new requests and rejects late ingestion even when remote revocation is unavailable.
- Accepted history remains usable unless deletion is separately selected; local key removal is not claimed as remote revocation.

## Dependencies and decisions

Uses F-075, F-091, F-242, F-246, F-250. Read [connector architecture](../../connectors/architecture.md) and [source contracts](../../connectors/source-contracts.md). Select source-specific eligibility and tests before implementation.
