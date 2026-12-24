# F-206 — Plan lifecycle and milestone reminders

Status: In the app.

## Purpose

Keep intention, commitment, payment, and fulfillment understandable throughout a plan.

## Scope

- Support draft, active, on-hold, completed, and cancelled plan states plus archive visibility. Record reasons and dates for postponement, cancellation, and reopening.
- Track ordered/booked, delivered/event-completed, and paid/part-paid/unpaid facts separately. Confirmed commitments need user-recorded evidence.
- Set optional reminders for saving review, quote expiry, payment deadline, booking review, or event date through common reminder controls.
- On cancellation, review pending reminders and funding release; retain actual payments and unsettled deposits. Reopening never recreates payments or allocations silently.

## Acceptance

- Booking tickets or reaching a deadline does not mark them paid. Delivery does not prove a transaction exists.
- Cancelled plans stop future reminders under the selected policy but do not reverse actual charges. Denied notifications leave in-app milestones readable.

## Dependencies and decisions

Completion needs fulfillment and settled required stages or explicit waiver. Pause/cancel changes intentions, not payments or surviving contracts. Unused funding release and reopening are reviewed. Archive is visibility; trash recovery is 30 days. Detailed audit is optional, technical versions mandatory. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
