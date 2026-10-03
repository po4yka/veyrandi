# F-044 — Debts and repayments

Status: Planned. This document defines future scope, not implemented behavior.

## Purpose

Track personal obligations and receivables with partial settlements and a clear remaining amount.

## Scope

- Create money owed by or to a person, with currency, dates, notes, and linked records.
- Record partial repayments, adjustments, and a settled state.
- Show principal, repayments, remaining amount, and the chronological settlement history.
- Keep debt status separate from account cash, shared spending, and forecast availability.

## Acceptance

- A partial repayment reduces the open amount and remains linked to the corresponding cash record.
- A payment above the remaining obligation or a failed save requests correction; it does not silently erase the debt.

## Dependencies and decisions

Needs counterparties, transactions, and shared bill records. Decide overpayments, interest, write-offs, reversals, cross-currency settlement, and which obligations affect net worth or budgets.
