# F-084 — Home Screen and Lock Screen widgets

Status: Planned.

## Purpose

Keep a selected financial question visible outside the main app.

## Scope

- Plan spending, income, accounts, cash, credit, budgets, goals, and upcoming-event views.
- Label data with the selected date, period, space, and currency.
- Offer privacy-safe amounts and compact alternatives.
- Open the relevant in-app record or view when activated.
- Show last refresh or stale state when data cannot be updated.

## Acceptance

- A widget opens the matching space and period, with the same defined figure as the app.
- Locked, unavailable, or stale data uses a truthful placeholder and does not expose private amounts or invent a current value.

## Dependencies, defaults and gates

Use scoped read results and generic/private lock-screen output by default; financial values require explicit surface permission. Refresh and interactive families need platform acceptance. F-229 opaque shortcut buttons remain conditional on documented OS support. Unavailable refresh is visible rather than a saved-data claim.

Use the [product baseline](../../product-decisions.md),
[domain model](../../domain-model.md), and
[security and recovery](../../architecture/security-and-recovery.md) as applicable.
