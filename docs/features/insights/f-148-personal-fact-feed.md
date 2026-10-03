# F-148 — Personal financial fact feed

Status: Planned.

## Purpose

Present interesting financial comparisons with an inspectable calculation and enough context to understand what each statement means.

## Scope

- Offer world/country position, purchase-time, recurring-cost, and purchasing-power cards only when their prerequisites pass.
- Show metric, comparison population, reference year, personal input basis, formula, uncertainty, and a route to source details.
- Support filters, favorites, hide/revisit, and recalculation after corrected inputs or revised datasets. Distinguish saved snapshots from current results.
- Offer optional summaries and reminders with separate frequency controls. Preview any shared card and retain its basis, date, and qualification.

## Acceptance

- A synthetic 80th income percentile card describes income and its covered population; it cannot say that the user owns more wealth.
- An invalidated card becomes unavailable or qualified; saved/shared output cannot silently receive a different date, amount, or population.

## Dependencies and decisions

Depends on F-140–F-147, F-150–F-153, F-066, and F-082. Decide selection, rounding, wording, frequency, and saved-history retention. Compute facts deterministically. Optional AI can explain approved facts under F-076; it cannot invent numbers or evidence.
