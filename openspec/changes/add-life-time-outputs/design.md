## Context

This is stage 4 of the life-time work. It adds the opt-in widget and the opt-in local reminder for the day count and the period work-time total, and the revoke of published values. It depends on `add-life-time-estimate` (the day count) and on `add-life-time-display` (the period work-time total and the wording). The earlier single change was split by stage, as the owner decided on 2026-11-27.

The widget rules are in `DESIGN.md` section 16. The reminder is one type in `NativeNotificationSettings`.

## Goals / Non-Goals

**Goals:**

- Offer the day count and the period work-time total in a widget and a local reminder, each with its own opt-in.
- Publish only display values and their dates.
- Remove the published values when the person turns an output off, hides amounts, locks the app, or deletes the profile.

**Non-Goals:**

- Publishing profile inputs to any output.
- A money widget in the life-time unit. Money widgets keep the money unit (`add-life-time-display`).

## Decisions

### 1. Shared decisions from the display change

This change takes from `openspec/changes/add-life-time-display/design.md`, decision 2 (positioning), the bullet on the widget and the reminder: separate opt-ins, a disclosure that Apple may display the values on a lock screen or paired device, privacy-sensitive marking, `show-amounts-in-widgets`, local reminders for specific dates, and the period and last update of each total.

From decision 3 (interface placement) in the same file it takes the Widget row (the day count, in the small family and in the Lock Screen families) and the Notifications row (one reminder type with the day count and the period total).

## Risks / Trade-offs

- [A widget or a notification shows a remaining-life number on the lock screen to other people] → Both outputs start off. Hide amounts and the app lock revoke the published values. The app removes its snapshots and notification requests, clears delivered life-time reminders, and requests a widget reload. A previous render can remain until the system refreshes it. The app cannot recall a value that a person has already seen.

## Open Questions

None. The owner answers that apply are in `openspec/changes/add-life-time-display/design.md` and `openspec/changes/add-life-time-estimate/design.md`.
