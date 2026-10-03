# J-040 — Service setup through payment and cancellation

Status: Planned.

## Goal and linked features

Keep one service understandable from its initial trial through observed payment and later cancellation. Linked features: [F-060](../../features/experience/f-060-subscription-records.md), [F-061](../../features/experience/f-061-service-lifecycle.md), [F-062](../../features/experience/f-062-service-history.md), [F-063](../../features/experience/f-063-service-templates.md), [F-064](../../features/experience/f-064-service-cost-views.md), [F-065](../../features/experience/f-065-upcoming-events.md), [F-066](../../features/experience/f-066-reminder-controls.md).

## Preconditions

Synthetic data contains a private book, one payment account, and no record for the example service. The user can enter records manually.

## Main path

1. Choose an available brand template or use manual offline entry. Edit its defaults and create a trial with a first charging date. Review currency, interval, and amount before saving.
2. Open Upcoming and confirm that the trial end and first charge have distinct labels. Enable a reminder and inspect its date.
3. After an actual payment is available, link it to the service. Compare paid cost with the normalized cost; neither view adds another payment.
4. Enter a future effective price change, then record cancellation with its effective date. Archive the service after the final expected event.

## Result

History retains the original payment and previous price. Future events reflect the confirmed tracking state, and an expected charge remains separate from a paid transaction.

## Recovery and alternatives

Denied notification permission leaves Upcoming usable. Invalid schedules preserve the draft. An uncertain cancellation date shows unresolved tracking information rather than inventing a provider result.

## Selected defaults and activation gates

Pause skips occurrences without shifting the calendar; users can choose an effective date for condition changes or cancellation. Default month-end handling uses the last valid day. The creation timezone is retained. Due events create obligations/drafts, not confirmed payments; early payment satisfies the linked occurrence.

Follow [F-061](../../features/experience/f-061-service-lifecycle.md) and the
[product baseline](../../product-decisions.md). Synthetic steps are acceptance
inputs; conditional provider/security routes need observed evidence.
