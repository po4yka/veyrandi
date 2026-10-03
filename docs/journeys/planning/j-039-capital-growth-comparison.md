# J-039 — Compare capital growth assumptions

Status: Planned. This is a future user journey, not verified runtime behavior.

## Goal and linked features

Compare possible future capital values and preserve the distinction between contributions and valuation gains.

[F-007](../../features/records/f-007-currencies-and-rates.md), [F-040](../../features/planning/f-040-savings-goals.md), [F-042](../../features/planning/f-042-investment-valuation-allocation.md), [F-043](../../features/planning/f-043-net-worth-assets-liabilities.md), [F-106](../../features/planning-additions/f-106-capital-growth-scenarios.md).

## Preconditions

Selected confirmed assets total 100, with no included liability. A scenario has a stated horizon, zero return, zero inflation, zero costs, and no planned contributions.

## Main path

1. Inspect the starting holdings, valuation dates, and inclusion rules used by the scenario.
2. Calculate the baseline and confirm an end estimate of 100 in nominal and inflation-adjusted views.
3. Create a comparison with different user-entered contributions and return assumptions. Inspect its separated contribution and valuation components.
4. Change a recorded holding or rate, then inspect the retained scenario's stale-input state before recalculation.

## Result

Actual net worth remains unchanged by scenario creation. Can the user inspect which assumptions cause a difference? Yes. A modeled gain creates no receipt, purchase, or investment order.

## Recovery and alternatives

Missing rate basis, stale starting valuation, invalid horizon, or unavailable conversion qualifies or blocks the estimate. Canceling calculation leaves prior results available with their dates.

## Decisions

Retain compounding, flow timing, costs and uncertainty in a snapshot. Inflation is optional and requires a sourced compatible basis. Current comparisons recalculate; historical snapshots keep their old inputs. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
