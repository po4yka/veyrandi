# F-039 — Upcoming calendar and reminders

Status: Planned. This document defines future scope, not implemented behavior.

## Purpose

Make dated obligations easy to inspect without treating a scheduled event as an observed payment.

## Scope

- Provide day, week, month, and chronological views of planned income and expenses.
- Show period totals, daily amounts, category labels, and links to occurrence details.
- Configure reminder lead time, delivery time, and multiple reminders where needed.
- Distinguish overdue, postponed, approved, skipped, and completed items; include text alternatives for calendars.

## Acceptance

- A selected calendar day opens the same occurrences and total shown in the chronological view.
- A timezone change or denied permission produces a visible reminder status; it does not silently confirm or erase an obligation.

## Dependencies and decisions

Needs recurring occurrences and subscription lifecycle events. Decide global versus per-item settings, DST rules, privacy, reminder rescheduling, and aggregation of several same-day events.
