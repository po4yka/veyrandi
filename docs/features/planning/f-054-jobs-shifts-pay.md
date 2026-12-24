# F-054 — Jobs, shifts, and pay estimates

Status: In the app. Jobs, shifts, pay terms, the job order, and the monthly estimate against received pay work.

## Purpose

Connect recorded work to estimated earnings without implying that a shift proves an actual income payment.

## Scope

- Create multiple jobs with names, pay inputs, and user-selected ordering.
- Record dated shifts, hours, breaks, and notes.
- Show estimated earnings, recorded receipts, and their difference by job or period.
  The job page lists each month with shifts or linked income, newest first (three, then Show older months). A month
  shows the estimated net pay, the received amount of the linked income records, and received minus estimate. An
  estimate or a received total that cannot be calculated shows Unavailable, and its difference too. The estimate and the
  difference carry "≈". Amounts of another currency are not
  summed. Hidden-amount mode hides them.
- The order of the jobs is the order of the stored jobs array. A new job goes last. Swipe a job right in Life tools
  for Move up or Move down. Every job list (Life tools, pickers, Mac) uses this order.
- Convert a planned purchase price into estimated work hours using a chosen pay basis.

## Acceptance

- A corrected shift updates the earnings estimate and purchase-hours view without changing confirmed income.
- Invalid time spans, missing pay inputs, or a zero pay basis block the affected estimate and identify the correction needed.

## Dependencies and decisions

Support fixed/hourly/piece pay, effective rate changes, captured zones, unpaid breaks, optional overtime multipliers and user-entered deductions. No employment-law calculation is implied. Work estimates stay separate from actual income. F-144 uses a selected pay basis; F-145 uses a distinct savings basis. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
