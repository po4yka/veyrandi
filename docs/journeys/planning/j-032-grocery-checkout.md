# J-032 — Finish shopping and confirm checkout

Status: Planned. This is a future user journey, not verified runtime behavior.

## Goal and linked features

Use a shopping estimate during the trip, then record the real checkout amount once.

[F-001](../../features/records/f-001-manual-transactions.md), [F-015](../../features/records/f-015-receipt-image-extraction.md), [F-022](../../features/records/f-022-capture-review-and-reconciliation.md), [F-032](../../features/planning/f-032-budget-inclusion-rules.md), [F-056](../../features/planning/f-056-grocery-list-running-total.md), [F-085](../../features/experience/f-085-system-entry-search.md).

## Preconditions

A shopping list has known item estimates totaling 30. The selected grocery category has 100 available, and checkout spending is not yet recorded.

## Main path

1. Open the list through an available shortcut and inspect its estimated running total.
2. Check items as they enter the basket; inspect unknown prices separately from known totals.
3. At checkout, enter or extract the actual receipt amount of 32 and review its category and account.
4. Save once, then inspect the source expense and grocery availability of 68.

## Result

Confirmed spending is 32. The list estimate remains a planning value. Does checking a basket item create an expense? No. The receipt candidate and manual record resolve to one actual entry.

## Recovery and alternatives

An extraction error permits manual correction. A failed save preserves the candidate and leaves availability at 100. Disabled Live Activities or Dynamic Island presentation leave the ordinary list usable.

## Decisions

Support quantity/unit/discount/tax estimates. Checkout actual links once and preserves estimate variance; marking a list complete does not record expense. System activity creation/termination needs platform evidence. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
