# J-127 — Pause or cancel a plan with outstanding charges

Status: Planned.

## Goal and linked features

Pause or cancel a plan with outstanding charges. Features: F-206, F-066, F-204, F-207, F-075.

## Preconditions

The plan has reminders, assigned funds, and possibly an actual advance or unsettled deposit.

## Main path

1. Open the plan and choose pause, postpone, or cancel with a reason and date.
2. Inspect changes to milestone reminders and future forecast inclusion.
3. Review which unused assignments can be released; keep funds needed for surviving commitments visible.
4. Confirm the change while retaining actual payments, refund expectations, and deposit exposure.
5. Archive the plan or explicitly reopen it later without restoring payments or funding automatically.

## Result

Cancellation changes intention and pending controls, while paid records and external obligations remain inspectable.

## Recovery and alternatives

Notification denial leaves milestones in-app. A pending refund is not received cash. A cancellation cannot end an external contract. Deletion uses scoped review and never silently deletes linked ledger records.

## Decisions

Pause/cancel excludes cancelled intentions from forecast but retains surviving commitments and actuals. Release unused funds only through reviewed command; reopen explicitly. Archive changes visibility; trash recovery is 30 days. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
