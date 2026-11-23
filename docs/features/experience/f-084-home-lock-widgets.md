# F-084 — Home Screen and Lock Screen widgets

Status: Planned.

## Purpose

Keep a selected financial question visible outside the main app.

## Scope

- Plan spending, income, accounts, cash, credit, budgets, goals, and upcoming-event views.
- Label data with the selected date, period, space, and currency.
- Show real amounts and names. On a locked device and in hidden mode, the system
  mask covers the values (owner decision 2026-11-22; [DESIGN.md section 16](../../design/spec/16-widgets.md)).
- Offer compact alternatives for the small and Lock Screen families.
- Open the relevant in-app record or view when activated.
- Show last refresh or stale state when data cannot be updated.

## Acceptance

- A widget opens the matching space and period, with the same defined figure as the app.
- On a locked device and in hidden mode, the system mask covers each amount and name.
- A locked app shows the block name and the lock symbol with no figure.
- Unavailable or stale data uses a truthful placeholder or the time of the data, and does not invent a current value.

## Dependencies, defaults and gates

Use scoped read results. The owner decision of 2026-11-22 replaces the earlier default of generic Lock Screen output with a separate permission for financial values: a widget shows its values, and the system mask is the control on a locked device and in hidden mode. This is not built; the code still follows the earlier default. The decision covers widgets only, not Live Activities or notifications. Refresh and interactive families need platform acceptance. F-229 opaque shortcut buttons remain conditional on documented OS support. Unavailable refresh is visible rather than a saved-data claim.

Use the [product baseline](../../product-decisions.md),
[domain model](../../domain-model.md), and
[security and recovery](../../architecture/security-and-recovery.md) as applicable.
