# J-038 — Fund and repay a credit card purchase

Status: Planned. This is a future user journey, not verified runtime behavior.

## Goal and linked features

Reserve actual cash for a card purchase, then record repayment without duplicating spending.

[F-001](../../features/records/f-001-manual-transactions.md), [F-002](../../features/records/f-002-transfers-and-fees.md), [F-031](../../features/planning/f-031-category-envelopes-groups.md), [F-045](../../features/planning/f-045-credit-card-planning.md), [F-100](../../features/planning-additions/f-100-cash-backed-funding.md), [F-101](../../features/planning-additions/f-101-budget-reallocation.md), [F-105](../../features/planning-additions/f-105-credit-card-reserves.md).

## Preconditions

Eligible cash is 100. Groceries hold a funded allocation of 60, another category holds 40, and card liability and repayment reserve both start at zero.

## Main path

1. Record a grocery purchase of 40 on the card. Inspect groceries available 20 and repayment reserve 40.
2. Confirm cash remains 100 while liability becomes 40 and purchase spending becomes 40.
3. Record a repayment transfer of 40 from cash to the card and inspect its linked reserve effect.
4. Reconcile the accounts and open spending and funding details for the purchase and repayment.

## Result

Cash becomes 60, liability and reserve become zero, and spending remains 40. Can the user distinguish reserved cash from a credit limit? Yes. Remaining category allocations total 60.

## Recovery and alternatives

An unfunded purchase increases liability and shows a reserve shortfall. A failed linked save changes no confirmed values. A refund requires reversal of its purchase and reserve effects; it cannot silently create new income.

## Decisions

Old debt has explicit opening and target. Purchase, reserve change and cash/card effects commit atomically. Interest, refunds, statement credits and overpayment have distinct reviewed effects; repayment is not another expense. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
