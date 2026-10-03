# F-061 — Trials, prepaid plans, and fixed terms

Status: Planned.

## Purpose

Show when a service starts charging, renews, or stops providing access.

## Scope

- Represent trial duration, charging start, prepaid coverage, fixed-term end, and renewal intent separately.
- Support custom trial lengths and a known end date.
- Use distinct labels for renewal, first charge, trial end, and access end.
- Preserve schedule dates when a plan is paused or its end is revised.

## Acceptance

- A trial and a prepaid plan produce different event labels and do not imply the same billing action.
- An end date before the start is rejected; no reminder or ledger entry is created from that invalid plan.

## Dependencies and decisions

Depends on F-060 and date rules. Decisions remain open for pause semantics, grace periods, immediate versus end-of-cycle changes, and timezone ownership. Derived events must remain distinct from observed payments, including when the user records a payment early.
