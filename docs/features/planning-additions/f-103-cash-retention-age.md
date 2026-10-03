# F-103 — Cash retention age

Status: Planned. This document defines future scope, not implemented behavior.

## Purpose

Show how long received cash remained in the plan before it was spent, using an explained historical measure.

## Scope

- Calculate a cash retention measure from eligible confirmed inflows and cash outflows.
- Show its trend and the input records used for each result.
- Explain the treatment of card repayments, transfers, refunds, and opening balances.
- Keep historical retention separate from a forecast of how long current cash can cover future costs.

## Acceptance

- For one eligible receipt followed by one eligible cash expense seven days later, the corresponding elapsed time is seven days under the selected method.
- Incomplete history or unresolved inflow matching shows an unavailable or qualified measure; it never reports zero as a substitute for missing evidence.

## Dependencies and decisions

Needs F-001 records, F-002 transfers, F-047 reports, and F-100 cash scope. Decide inflow allocation order, sample window, opening history, currency treatment, and recalculation after corrections. No universal target or financial safety guarantee is implied.
