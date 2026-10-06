# F-104 — Debt payoff scenarios

Status: Planned. This document defines future scope, not implemented behavior.

## Purpose

Compare repayment schedules before the user changes a debt plan, with explicit interest and payment assumptions.

## Scope

- Enter balances, annual rates, minimum payments, start dates, and a total repayment budget for debts.
- Compare smallest-balance-first and highest-interest-first schedules while preserving minimum payments.
- Preview extra payments, payment priority, estimated completion dates, and total interest.
- Show promotional-rate periods, payment pauses, and the assumptions needed to calculate them.
- Apply a selected repayment plan separately from confirmed payment records.
- Present a selected repayment plan as a story page (DESIGN.md §7, owner decision of 2026-10-06).

## Acceptance

- Changing an extra payment updates the scenario schedule and estimated interest; existing balances and actual repayments remain unchanged.
- A budget below minimum payments, invalid rate, or non-decreasing balance shows an infeasible or unavailable result with its cause.

## Dependencies and decisions

Use user-entered effective rates, accrual conventions, fees, promotional intervals and early-payment terms. Support named payoff ordering with explicit priority/stable ties. Use checked rounded money; retain scenario input snapshot. No lender terms or payment execution are inferred. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
