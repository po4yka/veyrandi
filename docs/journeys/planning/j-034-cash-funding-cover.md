# J-034 — Fund actual cash and cover overspending

Status: Planned. This is a future user journey, not verified runtime behavior.

## Goal and linked features

Assign received cash, then move a category reserve to cover a real expense shortage.

[F-001](../../features/records/f-001-manual-transactions.md), [F-031](../../features/planning/f-031-category-envelopes-groups.md), [F-033](../../features/planning/f-033-income-paycheck-plans.md), [F-100](../../features/planning-additions/f-100-cash-backed-funding.md), [F-101](../../features/planning-additions/f-101-budget-reallocation.md).

## Preconditions

Eligible cash totals 500. A future paycheck of 200 is expected but unreceived. No cash is assigned before this synthetic example begins.

## Main path

1. Inspect the funding breakdown and assign 100 to groceries, 100 to leisure, and 300 to obligations.
2. Confirm zero unassigned and 200 still expected. Record grocery spending of 130.
3. Review the 30 grocery shortage. Preview moving 30 from leisure and confirm the reallocation.
4. Inspect grocery availability zero, leisure availability 70, and the dated allocation change.

## Result

Cash is 370 after spending. Remaining allocations also total 370. Does the future paycheck provide extra funds for cover? No. Reallocation changes neither cash nor the original 130 expense.

## Recovery and alternatives

Attempting to move more than the source availability leaves the shortage visible. Save failure changes neither category. A concurrent allocation change requires a new preview; previous confirmed history remains available.

## Decisions

Net eligible signed cash balances, exclude pending evidence and expected pay, and disclose future reservations. Protected funds need reviewed release. Reallocation is atomic and correction exposes resulting shortages rather than creating cash. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
