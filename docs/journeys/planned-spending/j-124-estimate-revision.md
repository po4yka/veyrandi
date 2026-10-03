# J-124 — Revise an estimate and compare variants

Status: Planned.

## Goal and linked features

Revise an estimate and compare variants. Features: F-203, F-208, F-205.

## Preconditions

Two candidate variants have dated manual prices. Currency and comparison horizon are selected.

## Main path

1. Open the current estimate and inspect included fees, quantity, quote date, and unresolved extras.
2. Add another variant and align delivery, taxes, running-cost horizon, and currency assumptions.
3. Compare low/target/high estimates, known running costs, and supported salary/work/saving equivalents.
4. Select a variant, inspect resulting target and forecast changes, and confirm a revision.
5. Keep the previous reviewed estimate accessible alongside actual records.

## Result

A reviewed revision updates the plan and derived needs without altering confirmed spending or placing an order.

## Recovery and alternatives

Expired quotes remain stale; missing rates or wages leave affected comparisons unavailable. Unknown resale value cannot become a guaranteed saving. Optional AI explanation follows its separate scope and consent flow.

## Decisions

Retain dated estimate revisions, separately included tax/delivery/contingency and stated running horizon. User-set expiry marks stale evidence; missing components qualify totals. A changed quote never rewrites actuals. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
