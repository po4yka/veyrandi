# J-177 — Get tap feedback for a payment that is later declined

Status: Planned. This is a future user journey, not verified runtime behavior.

## Goal and linked features

Read Wallet tap feedback, then see that a declined payment changes no total.

[F-268](../../features/purchase-decisions/f-268-payment-tap-feedback.md), [F-019](../../features/records/f-019-apple-pay-capture.md), [F-022](../../features/records/f-022-capture-review-and-reconciliation.md).

## Preconditions

The Wallet automation is set up. The Eating out envelope has 120 left. Capacity is 640 for 8 days including today, so the allowance is 80 a day. Lock-screen text is generic.

## Main path

1. Tap to pay 40 at a cafe. The trigger fires and creates an Eating out draft of 40. Open the feedback in the app.
2. Inspect "Not confirmed". If confirmed: Eating out 120 − 40 = 80 left, and (640 − 40) ÷ 8 = 75 a day.
3. The terminal declines the payment. Open capture review. Inspect that the draft is unreviewed. Eating out is still 120 and the allowance is 80, because totals use confirmed actuals only.
4. Pay again with 40. A second draft arrives. Inspect the pair as a possible duplicate with both values.
5. Reject the first draft and confirm the second. Inspect Eating out 80 left and 75 a day.

## Result

The declined payment left no record and no effect on totals. The confirmed payment counted once.

## Recovery and alternatives

The trigger can time out and give no feedback; the user adds the payment by hand. Denied notifications keep the feedback in capture review. An unsupported event or an unregistered action shows a setup state from F-019. If both drafts are real purchases, the user keeps both.

## Selected defaults and activation gates

Feedback uses the draft and never claims that a payment succeeded. The Wallet trigger needs runtime evidence; see the [family guide](../../purchase-decisions/README.md) and [calculation rules](../../purchase-decisions/calculation-rules.md). Also see [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
