# F-248 — Connector health, refresh and recovery

Status: Planned.

## Purpose

Show actual connection freshness, gaps and recoverable failures.

## Scope

- Show per-account/dataset last successful refresh, covered interval, partial state, warnings and next available action.
- Distinguish expired access, rate limits, provider outage, unsupported schema, offline, cancellation and unknown completion.
- Offer safe retry, bounded rescan, reconnect, pause, or file/manual recovery; retain accepted data.
- Keep diagnostics sanitized and avoid exact refresh schedules or unlimited-access promises.

## Acceptance

- A failed refresh preserves history and never updates freshness as if a complete import succeeded.
- An API schema change becomes visible and can disable affected reads instead of silently dropping data.

## Dependencies and decisions

Uses F-068, F-089–F-091, F-246, F-249, F-252. Read [connector architecture](../../connectors/architecture.md) and [source contracts](../../connectors/source-contracts.md). Select source-specific eligibility and tests before implementation.
