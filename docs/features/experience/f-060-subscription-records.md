# F-060 — Subscription records

Status: In the app.

## Purpose

Track a service commitment without treating an expected charge as a confirmed payment.

## Scope

- Store service name, amount, currency, billing interval, start date, account reference, and optional notes.
- Support subscriptions, memberships, recurring bills, and manually entered services.
- Keep provider access and payment credentials outside the tracking record.
- Expose the current tracking state and next expected event in the detail screen.
- Store a type from a fixed list; a service template sets it, and the user can change it.
- Ask whether the service is still used, keep the answer with its date, and ask again after 90 days; a no shows the yearly cost under Could save without changing the subscription.

## Acceptance

- A valid record shows its original currency and next expected event without adding a ledger payment.
- An invalid amount or schedule identifies the field to correct and preserves the unfinished entry.
- Answering that a service is not used never pauses or cancels it.

## Dependencies, defaults and gates

Support calendar and custom intervals, variable charges and effective-dated conditions. Name, fiat amount/range, currency and schedule basis are required; account and category are optional until an actual payment is recorded. Partial/combined payment links reuse accepted ledger identities. Manual entry remains complete offline.

Use the [product baseline](../../product-decisions.md),
[domain model](../../domain-model.md), and
[security and recovery](../../architecture/security-and-recovery.md) as applicable.
