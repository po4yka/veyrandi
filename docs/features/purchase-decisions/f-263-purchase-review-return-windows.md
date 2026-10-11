# F-263 — Purchase review and return windows

Status: Planned. This document defines future scope, not implemented behavior.

## Purpose

Ask "Worth it?" after a purchase and remind the user before a return window closes.

## Scope

- Make an actual linked to a wait or check plan always eligible, at any amount. Make an expense in a category the user selected eligible at or above 50; the minimum applies only to this branch.
- Ask 14 days after the financial date. Answers: Worth it, Not sure, Not worth it, and an optional reason.
- Add an optional return-by date to an actual. Remind 2 days before it at the reminder time of day.
- Offer "Record a refund" through the existing refund path while the window is open. A recorded refund removes the pending return reminder.
- Keep the answer after an edit. Keep it and mark it refunded after a refund. Remove it from all rates when the actual is deleted.

## Acceptance

- A 120.00 expense on 10 Oct linked to a wait gets its review on 24 Oct. A 45.00 expense in a selected category is not eligible. A 30.00 actual linked to a wait plan is eligible.
- A return-by date of 24 Oct sends a reminder on 22 Oct at 09:00. A 120.00 refund on 20 Oct keeps "Worth it" and marks it refunded.

## Dependencies, defaults and gates

Reminders use [F-066](../experience/f-066-reminder-controls.md) with the purchase review and return window topics, generic lock-screen text, and the in-app overdue summary. Refunds are separate actuals linked by `RefundLink` through [F-207](../planned-spending/f-207-plan-actuals.md); an expected refund is not cash. A return-by date is a user-stated date, not proof of a return right; the app does not contact a shop. Answers feed [F-264](f-264-purchase-patterns.md). See the [family overview](../../purchase-decisions/README.md), [calculation rules](../../purchase-decisions/calculation-rules.md), [domain model](../../domain-model.md), and [data model](../../data-model.md).
