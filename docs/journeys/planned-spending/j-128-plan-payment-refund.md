# J-128 — Reconcile a purchase and a later refund

Status: Planned.

## Goal and linked features

Reconcile a purchase and a later refund. Features: F-207, F-001, F-003, F-022, F-059, F-093.

## Preconditions

Synthetic purchase estimate is 500; an existing confirmed purchase transaction is 480. No additional expense is needed.

## Main path

1. Match the existing transaction to the plan and validate its component allocation.
2. Inspect estimated 500, paid 480, and a 20 favorable variance under the same basis.
3. Review reservation consumption and release through funding rules; mark delivery/completion separately.
4. If the item is returned, link a confirmed 480 refund and inspect gross payment, refund, and net spending of zero.
5. Keep warranty or return evidence with the appropriate record; reopen the intention only through an explicit decision.

## Result

The plan compares estimate and actuals without duplication. Refunds update cash and net spending through their owning records.

## Recovery and alternatives

A changed or removed transaction invalidates totals. Partial allocations cannot exceed its amount. Promised refunds remain pending. Returning an item does not automatically fund a new purchase or recreate the old plan.

## Decisions

Use exact component payment/refund links, reviewed matching and capped partial allocations. Default refund-period expense and lifetime purchase net are separate. Completion/unused-fund release are reviewed; expected refund provides no funding. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
