# F-065 — Upcoming events and calendar

Status: In the app.

## Purpose

Help the user find the next required action and review a whole period.

## Scope

- Provide a chronological timeline and a month calendar for service events.
- Group same-day events without hiding additional items behind one logo.
- Distinguish next charge, annual renewal, trial end, and access end.
- Show period totals with the selected space and currency.
- Offer attention filters for user-selected high-impact events.
- Search by name, brand, or category; show active counts and sorting.

## Acceptance

- Selecting a calendar day opens all its events with service names, amounts, and event types.
- An empty period explains that no events are scheduled; invalid or incomplete schedules remain identifiable instead of disappearing.

## Dependencies, defaults and gates

Default views show the active space, sort by due day then priority and stable ID, and separate overdue from upcoming. Cross-space aggregation requires explicit selection and permission. Attention windows are editable; viewing an event never creates payment.

Use the [product baseline](../../product-decisions.md),
[domain model](../../domain-model.md), and
[security and recovery](../../architecture/security-and-recovery.md) as applicable.
