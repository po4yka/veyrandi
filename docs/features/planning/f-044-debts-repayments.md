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
- A payment above the remaining debt previews the resulting credit balance and requires explicit confirmation before saving. For principal 100 with principal payments of 70 and 40, the remaining principal is zero and the credit balance is 10; interest and fees stay separate.
- Invalid input requests correction. A failed save preserves the input and the saved debt balance, and offers Retry.

## Dependencies and decisions

Support owed/receivable principal, effective terms, interest/fees, partial and cross-currency settlements, explicit waivers and reversals. Overpayment is a credit balance. Principal settlement is distinct from consumed expense; linked liability account is counted once. User-entered terms have no lender authority. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
