# F-225 — Message and email finance capture

Status: Planned.

## Purpose

Turn selected communications into traceable finance candidates through user-configured workflows.

## Scope

- Use eligible Message/Email triggers and user-selected retrieval actions; restrict sender, subject, text, and eligible source criteria.
- Accept only supplied content with its available metadata. Separate transfer, refund, balance, invoice, and purchase text before extraction.
- Normalize through deterministic rules or separately approved AI draft extraction; preserve uncertainty and original source classification.
- Keep historical searches explicitly selected and bounded. Do not treat an event trigger as a full message/mail inbox API or verified bank feed.

## Acceptance

- An informational balance message creates no expense; a missing currency remains unresolved.
- An invoice email creates an unpaid candidate, not proof of payment. Repeated communication can link to an existing capture.

## Dependencies and decisions

Uses F-014, F-016, F-020, F-022, F-076, F-220–F-224. Select supported source formats, payload fields, privacy, and retention from runtime evidence. See [automation contracts](../../automation/action-contracts.md) and [platform eligibility](../../automation/platform-capabilities.md).
