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

## Dependencies and decisions

Needs F-036/F-060 schedules. F-104/F-106 enrich optional scenarios; F-147 supplies optional inflation context. Constant-price totals need no external data. Decide partial periods, price changes, rounding, stale snapshots, and refund matching. Arithmetic needs no AI and does not guarantee savings.
