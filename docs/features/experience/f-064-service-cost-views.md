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

## Dependencies and decisions

Depends on F-060 through F-062 and the shared currency contract. Decide inclusion of trials, inactive plans, refunds, variable amounts, and incomplete rates. Currency providers, refresh policy, and aggregation rules remain open; financial totals must use decimal values or explicit minor units.
