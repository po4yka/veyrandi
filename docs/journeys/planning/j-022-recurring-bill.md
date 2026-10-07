# J-022 — Confirm a recurring bill once

Status: Planned. This is a future user journey, not verified runtime behavior.

## Goal and linked features

Process a due obligation and link its actual payment without duplicate spending.

[F-004](../../features/records/f-004-dates-and-planned-records.md), [F-022](../../features/records/f-022-capture-review-and-reconciliation.md), [F-032](../../features/planning/f-032-budget-inclusion-rules.md), [F-036](../../features/planning/f-036-recurring-variable-bills.md), [F-037](../../features/planning/f-037-recurrence-processing-history.md), [F-039](../../features/planning/f-039-upcoming-calendar-reminders.md), [F-047](../../features/planning/f-047-reports-filters-drilldown.md).

## Preconditions

A recurring bill rule defines an estimated amount of 60, a due date, and approval before posting. No payment is yet confirmed.

## Main path

1. Open the due occurrence in the calendar and inspect its rule and processing state.
2. Postpone the occurrence, then return and enter an actual payment of 65 with its account.
3. Review a later captured candidate for the same payment and link it to the existing actual record.
4. Open the bill history and report. Inspect the estimate, actual amount, and one confirmed expense.

## Result

Confirmed spending is 65, not 125 or 130. The occurrence records the postponement and its actual link. Can the user inspect the five-unit difference? Yes.

## Recovery and alternatives

A failed save leaves the occurrence pending. Repeated processing keeps one result. A changed merchant or uncertain match requires review; skipping a plan does not erase a paid record.

## Decisions

Use rule-slot identity (the terms record is provenance) and durable command result. Due processing defaults to review draft; early/partial actuals cover the obligation once. Pause skips its interval, optional catch-up is reviewed, and rule edits default to future unpaid occurrences. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
