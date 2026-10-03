# J-036 — Reserve future cash and inspect retention

Status: Planned. This is a future user journey, not verified runtime behavior.

## Goal and linked features

Fund a future period with actual money and inspect a separate historical cash retention measure.

[F-001](../../features/records/f-001-manual-transactions.md), [F-030](../../features/planning/f-030-budget-cycles-rollover.md), [F-047](../../features/planning/f-047-reports-filters-drilldown.md), [F-100](../../features/planning-additions/f-100-cash-backed-funding.md), [F-101](../../features/planning-additions/f-101-budget-reallocation.md), [F-103](../../features/planning-additions/f-103-cash-retention-age.md).

## Preconditions

An eligible receipt of 100 has a known date. No earlier cash history is included in this synthetic example; the selected measure can expose individual elapsed times.

## Main path

1. Assign 60 to current needs and 40 to a future period. Inspect zero unassigned across both periods.
2. Seven days after the receipt, record an eligible cash expense of 20 and open its retention detail.
3. Inspect the seven-day elapsed time and the inputs included in any aggregate measure.
4. If current priorities change, preview returning ten from the future reservation and inspect both periods afterward.

## Result

Future reservation is an allocation of actual cash, not expected income. The spending detail shows seven days. Does historical retention guarantee that remaining cash covers seven future days? No.

## Recovery and alternatives

Insufficient receipt history shows a qualified or unavailable aggregate. Missing matching evidence does not become zero. A failed move preserves both periods; a correction marks dependent historical results for recalculation.

## Decisions

Default received-lot matching is FIFO with stated sample window. Transfers preserve age; opening without receipt history is unknown. Future assignment uses actual eligible cash and warns on shortages; retention is not guaranteed future coverage. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
