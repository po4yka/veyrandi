# F-078 — Optional diagnostics and support evidence

Status: In the app.

## Purpose

Help diagnose failures without collecting unnecessary financial or identity data.

## Scope

- Define optional diagnostic and product-event categories separately.
- Keep raw voice, receipts, notes, amounts, credentials, and private names out of events.
- Show consent state and any differences between test and release builds.
- Bound local event queues and remove unsent optional events after opt-out.
- Offer a user-reviewed, redacted support report.

## Acceptance

- A declined diagnostic choice leaves financial features usable and sends no optional event.
- Opt-out stops future optional collection and clears queued events; the UI accurately describes limits on recalling delivered events.

## Dependencies, defaults and gates

Diagnostics are off by default. Keep routine diagnostics local and redacted; external support export requires preview and a user-selected destination. Never include ledger contents, documents, credentials or raw AI context. Any remote diagnostic provider needs direct-access and retention approval.

Use the [product baseline](../../product-decisions.md),
[domain model](../../domain-model.md), and
[security and recovery](../../architecture/security-and-recovery.md) as applicable.
