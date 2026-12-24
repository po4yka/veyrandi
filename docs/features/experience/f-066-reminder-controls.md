# F-066 — Reminder schedules and delivery status

Status: In the app.

## Purpose

Give the user timely notice of service events and optional daily logging tasks.

## Scope

- Configure event lead times, time of day, and multiple reminders where needed.
- Keep service-event reminders separate from daily logging reminders.
- Expose per-item and global reminder controls.
- Recalculate notifications after plan edits, cancellation, timezone changes, or permission changes.
- Keep reminder text suitable for the selected privacy setting.

## Acceptance

- Changing a plan date replaces obsolete pending reminders and shows the resulting schedule.
- Denied notification permission produces an actionable status; the event remains available in Upcoming without a false delivery claim.

## Dependencies, defaults and gates

Schedule on device with explicit timezone/DST semantics and local notification limits. Default missed reminders become an in-app overdue summary rather than a flood. Generic lock-safe text is default. Calendar exports require permission. There is no application-server scheduler.

Purchase decision topics use the same controls: wait ended ([F-261](../purchase-decisions/f-261-waiting-period-reflection.md)), purchase review, and return window ([F-263](../purchase-decisions/f-263-purchase-review-return-windows.md)).

Use the [product baseline](../../product-decisions.md),
[domain model](../../domain-model.md), and
[security and recovery](../../architecture/security-and-recovery.md) as applicable.
