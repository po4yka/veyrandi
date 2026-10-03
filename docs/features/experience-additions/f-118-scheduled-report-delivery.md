# F-118 — Scheduled financial report delivery

Status: Planned.

## Purpose

Plan optional delivery of periodic financial reports, separate from an export that the user requests once.

## Scope

- Let the user select period, schedule, timezone, book, filters, format, and authorized recipients.
- Preview included expenses, income, categories, tags, balances, and sensitive fields before enabling delivery.
- Identify each report's data cutoff, currency basis, generation time, and delivery state.
- Support schedule pause, recipient changes, revocation, and visible failed-delivery recovery.
- Distinguish generated files, sent messages, recipient access, and retained copies.

## Acceptance

- A synthetic scheduled report includes only the approved book and fields, labels its period, and records one delivery outcome.
- An invalid recipient, revoked book access, or failed delivery cannot send unrelated content or retry indefinitely without a visible state.

## Dependencies and decisions

Depends on F-025, F-026, F-047, and privacy controls. Delivery service, secure links versus attachments, recipient verification, formats, cadence, retry policy, and retention remain open. Enabling this future feature requires separate user authorization for external delivery.
