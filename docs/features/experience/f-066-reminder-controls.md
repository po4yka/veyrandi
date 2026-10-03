# F-066 — Reminder schedules and delivery status

Status: Planned.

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

## Dependencies and decisions

Depends on F-061, F-065, F-077, and F-089. Decide local versus server scheduling, calendar limits, DST behavior, missed-event handling, and reminder retention. System delivery is not guaranteed; the app must distinguish scheduled, disabled, and unverified delivery states.
