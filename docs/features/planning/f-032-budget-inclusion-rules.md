# F-032 — Budget inclusion and allocation rules

Status: Planned. This document defines future scope, not implemented behavior.

## Purpose

Explain which records affect spending capacity so transfers, savings, and excluded records do not distort the budget.

## Scope

- Define expense-only budgets and filters for accounts, categories, tags, and spaces.
- Keep income, transfers, investment contributions, and asset valuations separate from ordinary expenses.
- Allow an explicit choice about whether goal contributions reduce available spending.
- Show included and excluded amounts and explain the calculation for remaining money.

## Acceptance

- A savings transfer changes the selected capacity calculation without inflating expense totals.
- An incomplete or conflicting inclusion rule shows a validation error and does not publish a plausible total.

## Dependencies and decisions

Transfers and savings assignments do not become consumed expense; interest/fees do. Default refunds reduce net expense in their financial period. Explicit exclusion wins. Eligible signed account balances, received funding and estimated future income remain separate measures. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
