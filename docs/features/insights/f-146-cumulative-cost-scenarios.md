# F-146 — Cumulative costs and alternative-use scenarios

Status: Planned. This document defines future scope, not implemented behavior.

## Purpose

Put repeated costs in context and compare future uses with explicit assumptions.

## Scope

- Show selected confirmed costs, refunds, cumulative total, and period.
- Project a recurring cost over a chosen horizon using price, frequency, start, and end assumptions.
- Compare continuing, reducing, or ending future costs and allocating the difference to goals or repayments.
- Reuse capital and debt scenarios for optional return, interest, fee, or inflation assumptions; separate principal from modeled gains.
- Keep past spending, future costs, and hypothetical redirected funds distinct.

## Acceptance

- A charge of ten per month for twelve future months totals 120 with constant prices and no fees; ending it before that horizon produces 120 hypothetical redirected funds.
- Missing frequency, invalid horizon, unsupported conversion, or contradictory assumptions blocks comparison. Creating a scenario changes no ledger or service contract.

## Dependencies, defaults and gates

Expand actual calendar occurrences with effective prices, partial periods and explicit horizon. Keep observed refunds separate from future assumptions. Saved scenarios retain calculation inputs and a revision notice. Constant-price totals need no source or AI and do not guarantee savings.

Use the [fact family](../../insights/README.md),
[product baseline](../../product-decisions.md), and
[domain calculation rules](../../domain-model.md).
