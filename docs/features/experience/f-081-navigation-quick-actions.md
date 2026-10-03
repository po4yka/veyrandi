# F-081 — Navigation, gestures, and reusable actions

Status: Planned.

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

## Dependencies and decisions

Depends on entry contracts, F-069, F-079, and F-082. Hub structure, gesture defaults, haptics, template ownership, and carousel overflow remain open. Bubbles or other alternate insight layouts must retain readable amounts and an accessible list equivalent.
