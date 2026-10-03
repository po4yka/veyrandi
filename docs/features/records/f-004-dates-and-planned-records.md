# F-004 — Exact dates and planned records

Status: Planned.

## Purpose

Keep actual transactions separate from future intentions. Users can plan purchases while reports and balances continue to describe confirmed records.

## Scope

- Set the transaction date, optional exact time, and applicable time-zone context.
- Enter past transactions without requiring historical records for every account.
- Create future expense, income, or transfer plans with an explicit planned state.
- Show plans beside upcoming events without silently posting them as payments.
- Link a confirmed record to its plan and retain the original planned values.
- Reuse F-202/F-207 links for multi-stage purchase or expense plans; one obligation and its actual payment cannot appear twice in forecasts or balances.

## Acceptance

- A future plan appears as planned and does not change the confirmed account balance.
- Confirmation creates or links one actual record and prevents the plan from being counted twice.
- Changing the device time zone does not silently move a confirmed record into another reporting date.

## Dependencies and decisions

Depends on ledger records, recurring schedules, and upcoming views. Decide date-only versus exact-time behavior, confirmation rules, and handling of missed or cancelled plans.
