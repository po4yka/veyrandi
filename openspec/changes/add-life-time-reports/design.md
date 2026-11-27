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

### 1. Interface placement

The category report uses the reporting currency and the unit selected under the `life-time-display` capability. The month review story has one page for the life time of that month's costs. The reflection question follows the total.

Category and month totals sum the signed time equivalents of their records. Use the same date and refund basis as the corresponding cost rows. Show a complete time total only when all included records have an equivalent.

## Risks / Trade-offs

Include the unit with each total so a person can distinguish money from work time.

## Open Questions

None.
