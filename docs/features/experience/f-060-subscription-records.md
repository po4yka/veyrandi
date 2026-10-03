# F-060 — Subscription records

Status: Planned.

## Purpose

Track a service commitment without treating an expected charge as a confirmed payment.

## Scope

- Store service name, amount, currency, billing interval, start date, account reference, and optional notes.
- Support subscriptions, memberships, recurring bills, and manually entered services.
- Keep provider access and payment credentials outside the tracking record.
- Expose the current tracking state and next expected event in the detail screen.

## Acceptance

- A valid record shows its original currency and next expected event without adding a ledger payment.
- An invalid amount or schedule identifies the field to correct and preserves the unfinished entry.

## Dependencies and decisions

Depends on money values, account references, and schedule rules. Supported intervals, variable charges, required fields, and the link to confirmed ledger entries remain open. [F-110](../experience-additions/f-110-ledger-subscription-discovery.md) plans reviewed discovery separately; manual entry must be a complete usable path.
