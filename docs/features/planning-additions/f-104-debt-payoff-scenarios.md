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

## Acceptance

- Changing an extra payment updates the scenario schedule and estimated interest; existing balances and actual repayments remain unchanged.
- A budget below minimum payments, invalid rate, or non-decreasing balance shows an infeasible or unavailable result with its cause.

## Dependencies and decisions

Needs F-044 debts, F-045 cards, F-034 forecasts, and F-039 due dates. Decide interest accrual, fees, rate changes, ordering ties, rounding, and early repayment rules. Results are estimates; no payment execution or lender terms are assumed.
