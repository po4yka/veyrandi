# F-038 — Installment plans

Status: Planned. This document defines future scope, not implemented behavior.

## Purpose

Spread a planned purchase into dated obligations while keeping its full cost and confirmed payments visible.

## Scope

- Create a purchase amount, installment count, schedule, currency, and paying account.
- Support weekly and monthly schedules and a credit-card-linked obligation.
- Show paid, due, remaining, and total installment amounts.
- Edit future installments, record an early payment, or close a plan with a stated reason.

## Acceptance

- Generated installments sum to the purchase amount with an explicit final rounding adjustment.
- An invalid count, inconsistent total, or failed posting prevents completion and preserves the unpaid obligation.

## Dependencies and decisions

Purchase cost is recognized once; principal installments sum exactly to it with explicit residual distribution. Repayment principal is not another expense; interest and fees are separate user inputs. Partial/early settlement retains exact coverage. Cancelling the schedule does not waive surviving debt. The financing cost check ([F-269](../purchase-decisions/f-269-financing-cost-check.md)) uses this payment schedule before a plan is created. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
