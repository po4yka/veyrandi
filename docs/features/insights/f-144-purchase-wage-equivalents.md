# F-144 — Purchase and period-cost wage equivalents

Status: Planned. This document defines future scope, not implemented behavior.

## Purpose

Explain purchase or period cost as an earnings equivalent. The interface names its work time as life that the person spent ("6 hours of your life", owner decision of 2026-11-27). No text says that a purchase shortens life.

## Scope

- Select confirmed costs, linked refunds, currency, and earnings period; show source records.
- Use a stated gross or net pay basis. The first version uses the pay that the person enters and has no jobs (owner decision of 2026-12-16). A later version combines jobs through total earnings and eligible hours, not averaged rates.
- Show work hours, work days of 8 hours (owner decision of 2026-12-16), and salary months or years with an observed period basis; label annualized estimates.
- Keep purchase costs, loan principal, interest, and transfers distinct; do not count repayments as another purchase.
- Recalculate after corrections and preserve cost and pay inputs.

## Acceptance

- A cost of 120 at 20 per eligible hour equals six hours. A linked refund of 20 changes the net cost to 100 and the equivalent to five hours.
- Zero, negative, missing, or incompatible pay inputs show an unavailable estimate; records remain unchanged.

## Dependencies, defaults and gates

Support explicit paid/actual-hours bases and, in a later version, selected jobs, variable-pay observation periods, net/gross choices and named salary periods. Keep annualized figures labeled and rounding reproducible. Missing positive pay/time produces unavailable. Local calculation needs no AI.

Use the [fact family](../../insights/README.md),
[product baseline](../../product-decisions.md), and
[domain calculation rules](../../domain-model.md).
