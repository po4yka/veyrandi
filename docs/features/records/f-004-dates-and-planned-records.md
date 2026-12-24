# F-004 — Exact dates and planned records

Status: In the app.

## Purpose

Keep actual transactions separate from future intentions. Users can plan purchases while reports and balances continue to describe confirmed records.

## Scope

- Retain financial date, optional event time and captured device zone, source date, bank booking/value dates and recording time.
- Save a future-dated actual explicitly; exclude it from earlier as-of balances.
- Enter past transactions without requiring historical records for every account.
- Create future expense, income, or transfer plans with an explicit planned state.
- Show plans beside upcoming events without silently posting them as payments.
- Link a confirmed record to its plan and retain the original planned values.
- Reuse F-202/F-207 links for multi-stage purchase or expense plans; one obligation and its actual payment cannot appear twice in forecasts or balances.

## Acceptance

- A future plan has no movement. A future-dated actual changes the as-of balance only from its financial date.
- Confirmation creates or links one actual record and prevents the plan from being counted twice.
- Changing the device time zone does not silently move a confirmed record into another reporting date.

## Dependencies and decisions

Depends on actuals, obligations and recurrence. Retain financial date, event time/zone, source date, booking date, value date and recorded instant. Reports default to financial date. Future-dated actuals are allowed and affect only applicable as-of balances; an intention needs explicit acceptance or authorized deterministic posting. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
