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

Needs F-005/F-006 account balances, F-007 rates, F-030 periods, and F-031 envelopes. Decide account eligibility, pending transactions, negative balances, cross-currency funding, and rounding. Funding does not transfer money between accounts.
