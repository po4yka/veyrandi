# F-041 — Investment trades and share holdings

Status: Planned. This document defines future scope, not implemented behavior.

## Purpose

Record investment activity with exact quantities and transaction provenance while keeping contributions separate from market changes.

## Scope

- Create named assets and record purchases, sales, quantities, prices, dates, currencies, and fees.
- Show trade history and current recorded share or unit quantities.
- Link cash movements to account records without counting a purchase twice.
- Support manual corrections with a visible reason and preserve source information.

## Acceptance

- A purchase followed by a partial sale produces the expected remaining quantity and linked cash movements.
- An invalid quantity, inconsistent sale, or failed save blocks the trade and leaves previous holdings intact.

## Dependencies and decisions

Later asset support records exact quantities, initial unknown cost basis, trades, cash links, fees, distributions, transfers and corporate actions. Support FIFO default, average and selected-lot cost basis; each result retains its method. Contributions are not gains and unknown realized return is not zero. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
