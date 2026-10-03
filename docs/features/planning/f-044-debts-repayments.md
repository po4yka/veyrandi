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

Support owed/receivable principal, effective terms, interest/fees, partial and cross-currency settlements, explicit waivers and reversals. Overpayment is a credit balance. Principal settlement is distinct from consumed expense; linked liability account is counted once. User-entered terms have no lender authority. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
