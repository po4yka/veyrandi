# J-077 — Inspect a published purchasing-power comparison

Status: Planned. This is a future user journey, not verified runtime behavior.

## Goal and linked features

Explain a price-index comparison from compatible published inputs and inspect its statistical meaning.

[F-007](../../features/records/f-007-currencies-and-rates.md), [F-047](../../features/planning/f-047-reports-filters-drilldown.md), [F-049](../../features/planning/f-049-period-comparison-year-review.md), [F-147](../../features/insights/f-147-published-cost-context.md).

## Preconditions

A recorded amount is 80. For this synthetic example, two accepted basket-index records have values 100 and 110 with matching geography, population, series, and reference basis. They are not retail item prices.

## Main path

1. Open the period comparison and inspect both source records, dates, units, and compatibility result.
2. Review the calculation: 80 multiplied by 110 divided by 100 gives a later basket equivalent of 88.
3. Inspect the explanation that basket price change describes an average reference population rather than this purchase or household.
4. If selecting cross-country purchasing-power context, inspect its reference year and statistical units separately from any market exchange-rate conversion.

## Result

Can the user trace 88 to the amount and both indexes? Yes. The original ledger amount stays 80. No official aggregate is substituted for personal salary, individual item price, or a required living-cost basket.

## Recovery and alternatives

A missing, nonpositive, revised, or incompatible index suppresses or qualifies the affected comparison. An older accepted snapshot retains its date; it is not presented as a current observation. Local ledger review remains available without external context.

## Selected defaults and activation gates

Only an approved matching basket/index and transformation can establish context. Keep annual/monthly, household/person, mean/median and price-year meanings explicit. No guessed item prices or unsupported geographic comparison. Snapshot source vintage and rounding.

Follow [F-147](../../features/insights/f-147-published-cost-context.md) and the
[product baseline](../../product-decisions.md). Synthetic values do not establish
real population coverage or production provider approval.
