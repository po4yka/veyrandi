# F-100 — Cash-backed budget funding

Status: Planned. This document defines future scope, not implemented behavior.

## Purpose

Fund a spending plan with money already held in eligible accounts, while keeping expected income visible as a separate estimate.

## Scope

- Calculate an unassigned pool from eligible cash balances and existing available allocations across current and future periods.
- Assign actual available funds to categories; show funded amounts separately from desired targets and expected receipts.
- Keep credit limits, asset valuations, and unreceived paychecks outside the funding pool.
- Show the source accounts, excluded balances, and adjustments behind the pool.

## Acceptance

- With 500 eligible cash and 300 already assigned, assigning 200 leaves zero unassigned; an expected paycheck does not increase that pool.
- An allocation above available funds shows a shortage and requires correction; a failed save preserves all prior allocations.

## Dependencies and decisions

Default eligible cash/bank/savings signed balances are netted, then available funding is clamped at zero. Deposits need explicit liquidity eligibility. Pending evidence, credit, estimated refunds and asset values are not received funding. Cross-currency backing retains accepted basis; missing inputs block dependent assignments. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
