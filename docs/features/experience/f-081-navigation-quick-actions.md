# F-081 — Navigation, gestures, and reusable actions

Status: In the app.

## Purpose

Reduce repeated navigation while retaining visible and recoverable actions.

## Scope

- Plan persistent destinations for records, planning, services, and settings.
- Consider a task hub with vertical or carousel sections and two configurable shortcut positions.
- Offer visible equivalents for pull-down entry, long-press switching, period swipes, and optional shake gestures.
- Support reusable entry templates with editable amounts, categories, and tags; consider popover selectors.
- Keep unsaved drafts recoverable during navigation and dismissal.

## Acceptance

- A gesture and its visible action open the same destination with the same selected space.
- An accidental gesture or cancelled template leaves saved records unchanged and preserves any unfinished draft.

## Dependencies, defaults and gates

Use five native destinations and a labeled Add that opens the amount at once, with each other way of entry in the same form. Templates remain space-scoped; gesture shortcuts have visible accessible equivalents. Selection and draft ownership survive navigation and adaptive layout changes.

Use the [product baseline](../../product-decisions.md),
[domain model](../../domain-model.md), and
[security and recovery](../../architecture/security-and-recovery.md) as applicable.
