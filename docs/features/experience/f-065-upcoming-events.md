# F-065 — Upcoming events and calendar

Status: Planned.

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

## Dependencies and decisions

Depends on F-061, F-064, and F-083. Attention thresholds, overdue behavior, sorting ties, and cross-space aggregation remain open. Selecting an event must open its source record; viewing an event must never create a confirmed payment or cancel a service.
