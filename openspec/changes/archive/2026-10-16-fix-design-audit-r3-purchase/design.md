# Design

## Context

Lane R3B of the round 3 audit (`plans/design-audit-2026-10-15-round3.md`) covers data-filled flows. This change owns the purchase decision findings R3B-03, R3B-04, R3B-08, R3B-10, R3B-11, R3B-12, R3B-15, R3B-18 and the job findings R3B-05, R3B-06, R3B-07, R3B-19. DESIGN.md decides: every estimated or converted figure carries "≈", the word Estimate appears once in the hero caption, and the work-time qualifier is "Shown in money terms".

## Decisions

- Option basis rows are signed so the hero is the sum of the rows: consumption plus running cost minus expected resale. The refundable exposure is a cash item outside that sum and moves to its own row after the basis. The footer "Optional costs are not counted." shows only when the option has an optional cost.
- The comparison hero shows the absolute difference with "≈". Direction is a caption sentence that names the option that costs more. "Known cost total" becomes "Cost after resale" and "Estimated cash need" becomes "Cash needed now"; both values carry "≈". An unavailable earnings basis is one row.
- A decided plan shows the outcome: no clock glyph, the Wait group reads "Wait ended" with "Planned end", and the actions are Reopen plus Buy now (and Move to goal after Skip). A bought plan offers no action, because its linked record owns the outcome. "Not spent" replaces the repeated "Purchase price" caption and the duplicate row.
- `pd-records` carries its title and origin in `PD.records` state. A page opened from Purchase patterns returns to it.
- Job hours: the stored estimate keeps the arithmetic inputs, so the result page can show "price ÷ net pay an hour". The review plan gains an optional `foot` line.
- Seeded records get `kind` in `deriveFixture`: income for a positive amount, expense otherwise. The fixture has no transfer or refund.

## Declined or deferred

None at the start. Each declined finding is listed in `evidence.md`.
