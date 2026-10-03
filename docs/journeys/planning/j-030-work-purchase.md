# J-030 — Relate work to a purchase and warranty

Status: Planned. This is a future user journey, not verified runtime behavior.

## Goal and linked features

Compare work earnings with an intended purchase, then preserve its actual price and warranty information.

[F-001](../../features/records/f-001-manual-transactions.md), [F-033](../../features/planning/f-033-income-paycheck-plans.md), [F-040](../../features/planning/f-040-savings-goals.md), [F-054](../../features/planning/f-054-jobs-shifts-pay.md), [F-059](../../features/planning/f-059-wishlists-warranties.md), [F-066](../../features/experience/f-066-reminder-controls.md).

## Preconditions

A job has a stated hourly pay basis. A wishlist item costs 80; four hours of work at 20 per hour would cover its stated price before any chosen deductions.

## Main path

1. Record the completed shift and inspect expected pay of 80 with its assumptions.
2. Record and link an actual receipt of 80; confirm that the shift estimate creates no second receipt.
3. Buy the item for 75 and link the saved expense to the wishlist context.
4. Add its receipt and warranty dates. Open a reminder destination and inspect the purchase details.

## Result

Confirmed income is 80 and spending is 75. The work-hours comparison uses the selected pay basis; the original wishlist price remains separate from the actual 75.

## Recovery and alternatives

Invalid shift times block save. Missing pay assumptions qualify the comparison. Denied reminders leave warranty dates readable. A failed purchase save does not mark the item bought.

## Decisions

Effective pay terms support optional overtime, unpaid breaks and manual deductions. Selected pay/savings bases remain distinct. Warranty uses stated dates/proof; changed dates replace reminders. Missing pay or terms stays unresolved. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
