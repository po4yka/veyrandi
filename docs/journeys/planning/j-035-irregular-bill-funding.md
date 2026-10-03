# J-035 — Prepare for an irregular bill

Status: Planned. This is a future user journey, not verified runtime behavior.

## Goal and linked features

Accumulate a category reserve and distinguish a repeat contribution from a refill target.

[F-030](../../features/planning/f-030-budget-cycles-rollover.md), [F-036](../../features/planning/f-036-recurring-variable-bills.md), [F-039](../../features/planning/f-039-upcoming-calendar-reminders.md), [F-100](../../features/planning-additions/f-100-cash-backed-funding.md), [F-101](../../features/planning-additions/f-101-budget-reallocation.md), [F-102](../../features/planning-additions/f-102-category-funding-targets.md).

## Preconditions

A bill of 120 is due after three funding periods. Eligible cash is sufficient, the category starts at zero, and the user selects equal contributions with no interest.

## Main path

1. Create the bill context and a category target of 120 by the selected date.
2. Request a local funding proposal for selected categories. Inspect the suggested 40 contribution, priority, available cash, and any shortfalls; confirm the first allocation.
3. In the next period, inspect carried funds and confirm another 40 under the add-contribution rule.
4. After the third contribution, record the real bill of 120. Review the reserve and next target period.

## Result

The bill creates one expense of 120 when confirmed; contributions create no cash transfers or income. Can the user distinguish a refill target from an add-contribution target? Yes: a 100 refill with 40 held requests 60.

## Recovery and alternatives

Insufficient cash shows a shortfall rather than marking the target funded. Canceling a proposal or a failed allocation preserves the prior reserve. A changed due date or cash balance requires a new preview. AI consent is unnecessary.

## Decisions

Target uses explicit priority, partial funding and selected contribution periods. A zero-period deadline gives an unavailable result. Goal and bill reuse one target/allocation identity; accepted revisions preview reset and remaining need. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
