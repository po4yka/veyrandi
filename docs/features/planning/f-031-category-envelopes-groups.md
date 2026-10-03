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

Category hierarchy is acyclic. One split counts once within a budget; separate overlapping comparison budgets are not added as independent spending. Funding uses one shared target/allocation identity. Moving unused funding requires a reviewed command or explicit deterministic rule, never a hidden screen-local total. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
