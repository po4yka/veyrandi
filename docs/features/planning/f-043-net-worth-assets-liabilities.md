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

Needs balances, goals, valuations, and debt records. Decide valuation frequency, history retention, sign convention, exclusions, and safeguards against counting one underlying asset twice.
