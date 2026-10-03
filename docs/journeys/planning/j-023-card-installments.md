# J-023 — Track card installments and repayment

Status: Planned. This is a future user journey, not verified runtime behavior.

## Goal and linked features

Follow a purchase, its installment obligations, and repayments without counting the purchase twice.

[F-001](../../features/records/f-001-manual-transactions.md), [F-002](../../features/records/f-002-transfers-and-fees.md), [F-006](../../features/records/f-006-opening-balances-and-reconciliation.md), [F-038](../../features/planning/f-038-installment-plans.md), [F-039](../../features/planning/f-039-upcoming-calendar-reminders.md), [F-043](../../features/planning/f-043-net-worth-assets-liabilities.md), [F-045](../../features/planning/f-045-credit-card-planning.md).

## Preconditions

A card account has reconciled liability zero. The user selects purchase-based spending recognition and creates a purchase of 120 with three installments of 40.

## Main path

1. Save the purchase and inspect its linked card liability and installment schedule.
2. Open the first due installment and record a repayment transfer of 40 from a cash account.
3. Reconcile the card statement and show 80 still owed with two remaining obligations.
4. Open spending and net-worth views to inspect the purchase and repayment effects separately.

## Result

Spending remains 120 after the repayment. Cash and liability each fall by 40; the liability becomes 80. Does the installment schedule create three new purchase expenses? No.

## Recovery and alternatives

An inconsistent installment sum blocks confirmation. A failed transfer changes neither side. A statement mismatch remains visible until the user confirms a correction.

## Decisions

Recognize purchase expense once; principal repayments do not repeat it. Separate interest/fees and explicit residual units. Terms, statement dates and repayment allocations are user inputs; linked coverage remains exact and atomic. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
