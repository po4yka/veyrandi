# F-203 — Cost estimates and revisions

Status: In the app.

## Purpose

Explain the expected total and its uncertainty before a purchase or expense occurs.

## Scope

- Break down quantity, base price, fees, delivery, tax, optional extras, and explicit contingency. Identify which charges are already included.
- Accept an exact estimate or low/target/high amounts with currency, observation date, manual source, validity date, and confidence label.
- Preserve reviewed revisions and rate assumptions; show how a change affects funding and forecasts. Mixed-currency estimates retain original amounts.
- Keep unresolved components visible. A target range is an assumption, not a measured probability or a supplier guarantee.

## Acceptance

- For quantity two at 100 each plus a separately quoted 20 delivery fee, the total is 220, not 120 or 240.
- An expired quote or absent conversion qualifies the result. Revising an estimate cannot rewrite linked actual transactions.

## Dependencies and decisions

Use exact decimal and half-even rounded totals. Retain estimate revisions, included tax/fee/delivery/contingency and running-cost horizon. User-set expiry marks stale quotes; unknown components qualify totals. Sources are manual unless an approved direct lookup adapter is present. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
