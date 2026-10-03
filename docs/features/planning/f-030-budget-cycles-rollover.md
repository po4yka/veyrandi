# F-030 — Budget cycles and rollover

Status: Planned. This document defines future scope, not implemented behavior.

## Purpose

Plan spending over a period that matches the user's routine, with a clear start, end, and carry-forward rule.

## Scope

- Create daily, weekly, biweekly, monthly, yearly, and custom-cycle budgets with a chosen start date.
- Keep a one-cycle plan distinct from a plan that repeats; show past budget periods.
- Choose whether unused amounts and overspending carry into the next cycle.
- Show the cycle, currency, starting allocation, and rollover adjustment beside the total.

## Acceptance

- A custom start date produces visible, non-overlapping periods and a traceable rollover adjustment.
- An invalid date range or unavailable conversion blocks calculation with an explanation; previous values stay available.

## Dependencies and decisions

Needs ledger dates, currencies, and budget history. Decide timezone, month-end rules, rollover caps, rounding, and whether closed periods can be recalculated.
