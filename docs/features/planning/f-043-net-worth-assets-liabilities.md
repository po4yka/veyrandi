# F-043 — Net worth, assets, and liabilities

Status: Planned. This document defines future scope, not implemented behavior.

## Purpose

Combine included assets and obligations into an explainable estimate that remains distinct from spending capacity.

## Scope

- Record named non-cash assets and liabilities with value, currency, date, and source.
- Choose which accounts, goals, holdings, and debts contribute to the total.
- Show asset and liability subtotals, historical changes, and a compact trend.
- Expose manual valuations, missing prices, and excluded records beside the result.

## Acceptance

- A linked goal or investment appears once in the total, even when it also has an account representation.
- An unavailable valuation or conflicting inclusion marks the result incomplete and identifies the unresolved item.

## Dependencies and decisions

Use signed balances, dated asset ownership shares and debt direction. Link one economic position across representations to prevent duplicate asset/debt totals. Goals and funding do not add net worth. Historical snapshots retain quoted basis; missing valuation/rate makes the result incomplete. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
