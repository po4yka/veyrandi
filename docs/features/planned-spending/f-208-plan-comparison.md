# F-208 — Plan option comparison and financial context

Status: In the app.

## Purpose

Compare ways to satisfy an intention with traceable costs and user-selected assumptions.

## Scope

- Compare candidate variants, buy now/later, repair/replace, and optional expense components with consistent scope, currency, and dates.
- Include known one-time and running costs over a selected horizon; reuse service or maintenance estimates and label unknown resale values or price changes.
- Reuse work/salary/saving equivalents from F-144–F-147 with an explicit earnings basis. The interface names work time as life that the person spent; no text says that a purchase shortens life.
- Optionally ask the configured AI route to explain validated scenarios; review context and recipient under F-160–F-167. Keep manual comparison fully usable.

## Acceptance

- Two options with different horizons cannot appear as comparable totals without aligning assumptions or showing the difference.
- Missing wages yield an unavailable time equivalent, not zero hours. Choosing an option revises the plan only after confirmation and never buys it.

## Dependencies and decisions

Compare compatible variants, quantities, included costs and horizons using retained scenario basis. Recurring running cost references its obligation once. Missing estimates qualify comparison. AI explanations use scoped evidence and review, with verified route capability before use. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
