# J-173 — Answer a purchase review and record a refund inside the return window

Status: Planned. This is a future user journey, not verified runtime behavior.

## Goal and linked features

Answer "Worth it?" after a purchase, then record a refund inside the return window.

[F-263](../../features/purchase-decisions/f-263-purchase-review-return-windows.md), [F-066](../../features/experience/f-066-reminder-controls.md), [F-207](../../features/planned-spending/f-207-plan-actuals.md).

## Preconditions

A confirmed expense of 252 has the financial date 10 Nov and a link to a wait plan, so it is eligible at any amount. The reminder time is 09:00. Notifications are allowed.

## Main path

1. Open the purchase and set the return-by date to 30 Nov. Inspect the return reminder: 2 days before, 28 Nov at 09:00.
2. On 24 Nov, 14 days after 10 Nov, open the review prompt. Answer "Not worth it" and choose a reason.
3. On 27 Nov, record a refund of 252 through the existing refund path and link it to the purchase.
4. Inspect the net cost: 252 − 252 = 0. Inspect that the 28 Nov reminder is gone: a recorded refund removes the pending return reminder.
5. Reopen the review. Inspect that "Not worth it" is kept and marked "Refunded".

## Result

The refund is recorded once. The net cost is 0. The review answer stays with a refunded mark.

## Recovery and alternatives

A failed refund save keeps the net cost at 252 and the 28 Nov reminder. Denied notifications leave the return date and the review prompt visible in the app. A refund after the return-by date is still recorded. An edited actual keeps its answer. A deleted actual removes its answer from all rates.

## Selected defaults and activation gates

Review day is 14 after the financial date. The minimum of 50 applies only to expenses in selected categories; an actual linked to a wait or check plan is always eligible. Reminders use the topics of F-066. See [calculation rules](../../purchase-decisions/calculation-rules.md), [domain rules](../../domain-model.md), and [logical data](../../data-model.md).
