# J-170 — Share a product link, run the check, and start a 7-day wait

Status: Planned. This is a future user journey, not verified runtime behavior.

## Goal and linked features

Check a possible purchase from a shared link, then put it on a price-based wait.

[F-260](../../features/purchase-decisions/f-260-purchase-check.md), [F-261](../../features/purchase-decisions/f-261-waiting-period-reflection.md), [F-018](../../features/records/f-018-share-sheet-capture.md), [F-059](../../features/planning/f-059-wishlists-warranties.md).

## Preconditions

Shopping has 200 left. Capacity is 900 for 10 days including today. The goal saving rate is 12 a day, and the net hourly basis is 20. Shopping actuals in 90 days: 310, less a refund of 30.

## Main path

1. Share a product link from the browser. Inspect that only the link and title are processed. Enter price 240 and category Shopping.
2. Inspect the lines. Envelope: 200 − 240 = −40, "Over by 40". Allowance: (900 − 240) ÷ 10 = 66 a day. Goal delay: 240 ÷ 12 = 20 days. Work hours: 240 ÷ 20 = 12, an earnings comparison. Similar purchases: 310 − 30 = 280 net.
3. Choose Wait. The price 240 is in the 100 to below 500 tier, so the wait is 7 days: 1 Nov 18:30 to 8 Nov 18:30. Rate desire 4 of 5 and pick a reason.
4. Edit the price to 80. Inspect that the end date stays 8 Nov 18:30. The tier is fixed when the wait starts.

## Result

The wishlist shows one purchase plan with a 7-day wait, desire 4, and the link. The check is not stored. The ledger is unchanged.

## Recovery and alternatives

A failed save writes nothing. No envelope shows "No budget for Shopping". A missing pay basis or saving rate shows that line as unavailable, not zero. Denied notifications leave the end date in the Waiting list.

## Selected defaults and activation gates

Tiers: below 25 none, 25 to below 100 one day, 100 to below 500 seven days, 500 and above thirty days. A line whose owner is not delivered shows "Not available": goal delay and work hours wait for delivery slice 6, and the share route waits for slice 4. See [calculation rules](../../purchase-decisions/calculation-rules.md), [domain rules](../../domain-model.md), and [logical data](../../data-model.md).
