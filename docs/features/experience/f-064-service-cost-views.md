# F-064 — Subscription cost views and currencies

Status: Planned.

## Purpose

Explain the difference between average service cost, scheduled charges, and recorded payments.

## Scope

- Show normalized monthly or yearly cost with its calculation period.
- Show actual scheduled charges for the selected period separately.
- Link confirmed payments without presenting estimates as payment evidence.
- Retain original currency and display conversion rate, source, date, and rounding.
- Support category, payment-method, state, and currency grouping.

## Acceptance

- An annual plan shows a normalized estimate and its actual due-period charge as distinct values.
- A missing or stale conversion rate is visible and cannot silently become a rate of one between different currencies.

## Dependencies, defaults and gates

Show active forecast, actual payments and historical net cost separately. Trials and inactive contracts contribute only in their applicable periods; refunds use their actual dates. Variable amounts show ranges. Missing conversions produce partial totals, never a fabricated rate.

Use the [product baseline](../../product-decisions.md),
[domain model](../../domain-model.md), and
[security and recovery](../../architecture/security-and-recovery.md) as applicable.
