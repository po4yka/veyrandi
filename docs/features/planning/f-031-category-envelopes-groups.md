# F-031 — Category envelopes and groups

Status: Planned. This document defines future scope, not implemented behavior.

## Purpose

Give spending categories visible limits while allowing the user to review related categories as one group.

## Scope

- Create budgets for total spending or selected categories, including subcategories.
- Assign amounts to envelopes and collect them into named groups with aggregate totals.
- Show planned, spent, and remaining views with text values and progress indicators.
- Allow allocation changes between categories and identify plans that exceed the selected income basis or actual cash funding.

## Acceptance

- Changing one envelope updates its group and total without counting a record twice.
- Overspending stays visible; invalid or excessive allocation produces a clear warning instead of a misleading balanced plan.

## Dependencies and decisions

Needs categories, income plans, inclusion rules, and F-100 actual cash funding. Decide hierarchy depth, overlapping-budget treatment, allocation constraints, and whether unused category amounts can move automatically.
