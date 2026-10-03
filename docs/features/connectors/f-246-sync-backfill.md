# F-246 — Resumable feed refresh and historical backfill

Status: Planned.

## Purpose

Refresh and recover source history with safe checkpoints and honest coverage.

## Scope

- Fetch bounded pages/windows per selected account/dataset and declare ordering, inclusivity, lookback and history limits.
- Persist a page and its checkpoint consistently before advancing; expose staged, reviewed and committed states separately. For batch-based feeds, preserve the batch start and advance its final source cursor only after complete batch acceptance.
- Resume after interruption, rate limits, or cursor expiry with bounded backoff and reviewed rescan.
- Serialize overlapping work and refresh credentials; manual refresh is reliable entry, background scheduling remains best effort.

## Acceptance

- Failure during staging cannot advance past an unpersisted page or erase accepted history.
- Partial pages and unavailable older history remain visible; a successful request alone does not prove full coverage.

## Dependencies and decisions

Uses F-091–F-092, F-223, F-243–F-245, F-247–F-248. Read [connector architecture](../../connectors/architecture.md) and [source contracts](../../connectors/source-contracts.md). Select source-specific eligibility and tests before implementation.
