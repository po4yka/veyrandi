# F-073 — Sync queues, status, and conflict recovery

Status: In the app.

## Purpose

Keep synchronized copies consistent while exposing uncertainty and pending work.

## Scope

- Offer explicit opt-in sync with account, container, and service status.
- Queue local changes offline and identify confirmed uploads and downloads.
- Respect background limits and Low Power Mode; offer a manual retry.
- Handle duplicate delivery, concurrent edits, and unavailable storage.
- Explain stale data and recoverable conflicts without replacing records silently.

## Acceptance

- Reconnection applies a queued change once and shows when synchronization completes.
- A conflict or full cloud storage keeps both relevant values recoverable and never labels unsent edits as current on other devices.

## Dependencies, defaults and gates

Start local; add optional iCloud/device sync in a later stage with mandatory device-side E2EE. Keep explicit revision conflicts, bounded retries and per-space status. Key recovery, related-record commit recovery and role enforcement require observed acceptance. Cloud transport alone does not prove E2EE.

Use the [product baseline](../../product-decisions.md),
[domain model](../../domain-model.md), and
[security and recovery](../../architecture/security-and-recovery.md) as applicable.
