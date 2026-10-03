# F-078 — Optional diagnostics and support evidence

Status: Planned.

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

## Dependencies and decisions

Depends on F-075, F-076, and F-089. Provider, retention, identifier design, sampling, crash behavior, and support channels remain open. Privacy declarations must match actual flows before release. Diagnostics are not a justification to upload ledger contents or bypass user consent.
