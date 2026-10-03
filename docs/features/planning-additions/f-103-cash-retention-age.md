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

Default FIFO received lots track amount-weighted elapsed financial days over a stated window. Transfers preserve age; unavailable pre-anchor history is unknown. Revisions invalidate current results and retained snapshots show staleness. The measure is not a financial safety guarantee. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
