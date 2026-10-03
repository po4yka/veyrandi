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

## Dependencies and decisions

F-229 conditionally plans a user-selected opaque system shortcut button through the iOS 27 widget API. It does not provide a general in-app runner. Widget size/surface support needs validation; see [automation eligibility](../../automation/platform-capabilities.md).

Depends on the corresponding financial contracts, F-069, F-073, F-077, and F-082. Widget families, refresh limits, interactivity, defaults, and entitlement behavior remain open. Goal or grocery Live Activity integration may reuse approved values, but its lifecycle belongs to its own feature contract.
