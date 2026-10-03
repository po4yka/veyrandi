# J-075 — Compare work time with saving time

Status: Planned. This is a future user journey, not verified runtime behavior.

## Goal and linked features

Compare a remaining purchase goal with an observed saving pace while keeping earnings equivalents separate.

[F-002](../../features/records/f-002-transfers-and-fees.md), [F-034](../../features/planning/f-034-forecast-daily-allowance.md), [F-040](../../features/planning/f-040-savings-goals.md), [F-100](../../features/planning-additions/f-100-cash-backed-funding.md), [F-144](../../features/insights/f-144-purchase-wage-equivalents.md), [F-145](../../features/insights/f-145-savings-time-equivalents.md).

## Preconditions

A goal has 120 remaining. Synthetic contribution history supports 30 per calendar month. The wage basis is 20 per work hour. Inputs share one currency.

## Main path

1. Open the goal context and inspect its confirmed progress and remaining amount.
2. Select the monthly contribution basis and review its included records, dates, and exclusions.
3. Inspect four monthly saving periods from 120 divided by 30. Open the separate work equivalent of six hours from 120 divided by 20.
4. Change only the wage basis and confirm that the four saving periods stay unchanged. Preview a changed future saving schedule separately.

## Result

Can the user distinguish work effort from unchanged-pace saving periods? Yes. Neither calculation creates income, a contribution, or available cash. The saving estimate is conditional on the chosen rate and periods, with no promised completion or retirement date.

## Recovery and alternatives

An internal transfer does not become new income. Zero or negative saving pace shows unavailable or a shortfall. Missing history qualifies the rate; canceled schedule changes preserve the previous inputs and goal progress.

## Selected defaults and activation gates

Separate observed saving capacity, planned contributions and disposable surplus after selected obligations. Use explicit periods and positive capacity; forecasts state variable rates and remaining need. Refunds affect accepted periods. Retained estimates are snapshots and become stale when their inputs change.

Follow [F-145](../../features/insights/f-145-savings-time-equivalents.md) and the
[product baseline](../../product-decisions.md). Synthetic values do not establish
real population coverage or production provider approval.
