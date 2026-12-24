# F-064 — Subscription cost views and currencies

Status: In the app.

## Purpose

Explain the difference between average service cost, scheduled charges, and recorded payments.

## Scope

- Show normalized monthly or yearly cost with its calculation period.
- Show actual scheduled charges for the selected period separately.
- Link confirmed payments without presenting estimates as payment evidence.
- Retain original currency and display conversion rate, source, date, and rounding.
- Support category, payment-method, state, and currency grouping.
- Show decision points for the next 60 days: trial conversions, price changes, renewals with four or fewer charges a year, fixed-term ends, and expiring paying accounts, each with a decide-by date.
- Check the expected charges of the month against recorded payments and report matched, amount differs, more than one, waiting, or not found, without creating a link.
- Show overlaps of live subscriptions of one type and the payment exposure by account and currency.
- Offer a renewal calendar, a charge stream, months by type, a comparison of the next 12 months with the last 12, the share of monthly spending and income, a month or year amount switch, and a what-if that changes no record.

## Acceptance

- An annual plan shows a normalized estimate and its actual due-period charge as distinct values.
- A missing or stale conversion rate is visible and cannot silently become a rate of one between different currencies.
- A charge check result is never counted as a payment, and a what-if never changes the plan.

## Dependencies, defaults and gates

Show active forecast, actual payments and historical net cost separately. Trials and inactive contracts contribute only in their applicable periods; refunds use their actual dates. Variable amounts show ranges. Missing conversions produce partial totals, never a fabricated rate.

Use the [product baseline](../../product-decisions.md),
[domain model](../../domain-model.md), and
[security and recovery](../../architecture/security-and-recovery.md) as applicable.
