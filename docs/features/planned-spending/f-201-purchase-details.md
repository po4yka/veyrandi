# F-201 — Planned purchase details

Status: In the app.

## Purpose

Prepare a purchase intention with enough detail to estimate, fund, and later check the actual purchase.

## Scope

- Create a named item with category, quantity, notes, optional image/reference link, target date or flexible window, and priority.
- Keep desired characteristics and candidate variants with the intention; selecting a variant does not place an order.
- Record currency, estimate quality, required versus optional costs, and a linked funding target. Support draft save, edit, duplication, and manual templates.
- Distinguish a wanted item from a booked order, a confirmed payment, and possession. Warranty records follow F-059 only when applicable.

## Acceptance

- A plan with no known price can be saved as unresolved; it does not contribute an invented zero cost.
- Duplicating an item creates a new unfunded plan without copying transaction links, reservations, or completion.

## Dependencies and decisions

Plans support quantities/units, variants, required/optional components, references and retained draft. Name/type and destination identify a saved intention; unknown price/date remain missing. Reference privacy follows its space. Product lookup and price monitoring need an approved direct source. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
