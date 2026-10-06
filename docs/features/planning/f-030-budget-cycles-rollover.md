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

A custom month start applies only to budget periods; reports keep calendar months until the domain model defines report months (DESIGN.md §5). Support limit and cash-assignment modes, custom periods and selectable none/positive/signed rollover with optional caps. Historical views recalculate after correction; optional closed snapshots keep the old basis and display divergence. Use financial-day boundaries and disclosed month-end rules. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
