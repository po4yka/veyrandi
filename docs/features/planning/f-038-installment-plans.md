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

Needs recurrence processing, credit cards, and transaction links. Decide fees, interest inputs, partial payments, rounding, cancellation effects, and whether the purchase or its payments affect spending totals.
