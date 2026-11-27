## Context

This is stage 3 of the life-time work. It makes the category report follow the display unit and adds one page with the life time of the month to the month review story. It depends on `add-life-time-display`: the display unit, the default earning basis, and the wording come from that change. The earlier single change was split by stage, as the owner decided on 2026-11-27.

The category report is `NativeAnalyticsCategoriesPage`. The month review is a story (F-049).

## Goals / Non-Goals

**Goals:**

- Show the life time of each category when the life-time unit is selected.
- Show the life time of the month as one story page.

**Non-Goals:**

- A new root destination.
- A remaining-life estimate or a share of remaining life (`add-life-time-estimate`).

## Decisions

### 1. Shared decisions from the display change

This change takes from `openspec/changes/add-life-time-display/design.md`, decision 3 (interface placement), the Analytics row (the category report follows the display unit) and the Month review story row (one page with the life time of the month). Each value follows decision 4 of that file: time is one more display currency in the reporting currency.

Category and month totals sum the signed time equivalents of their records. Use the same date and refund basis as the corresponding cost rows. Show a complete time total only when all included records have an equivalent.

The question "was it worth this time?" appears in the month review, as decision 2 of that file states.

## Risks / Trade-offs

The earlier change recorded no risk that is specific to this stage. The risks of `openspec/changes/add-life-time-display/design.md` apply to each value that follows the display unit.

## Open Questions

None. The owner answers that apply are in `openspec/changes/add-life-time-display/design.md`.
