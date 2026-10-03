# F-073 — Sync queues, status, and conflict recovery

Status: Planned.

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

## Dependencies and decisions

Depends on F-069 through F-072 and F-089. Choose local-only or synchronized operation, provider, conflict rules, active-space policy, and retry limits before implementation. No claim of end-to-end encryption is approved until the chosen configuration supports it.
