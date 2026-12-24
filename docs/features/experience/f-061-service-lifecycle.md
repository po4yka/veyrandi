# F-061 — Trials, prepaid plans, and fixed terms

Status: In the app.

## Purpose

Show when a service starts charging, renews, or stops providing access.

## Scope

- Represent trial duration, charging start, prepaid coverage, fixed-term end, and renewal intent separately.
- Support custom trial lengths and a known end date.
- Use distinct labels for renewal, first charge, trial end, and access end.
- Preserve schedule dates when a plan is paused or its end is revised.

## Acceptance

- A trial and a prepaid plan produce different event labels and do not imply the same billing action.
- An end date before the start is rejected; no reminder or ledger entry is created from that invalid plan.

## Dependencies, defaults and gates

Pause skips occurrences without shifting the calendar; users can choose an effective date for condition changes or cancellation. Default month-end handling uses the last valid day. The creation timezone is retained. Due events create obligations/drafts, not confirmed payments; early payment satisfies the linked occurrence.

Use the [product baseline](../../product-decisions.md),
[domain model](../../domain-model.md), and
[security and recovery](../../architecture/security-and-recovery.md) as applicable.
