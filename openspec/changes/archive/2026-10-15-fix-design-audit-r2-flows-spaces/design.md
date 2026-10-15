# Design

## Context

The audit findings R2F-01, R2F-02, R2F-03, R2F-04, R2F-07, R2F-08, R2F-09, R2F-11, R2F-20, R2F-21, R2F-22, R2F-23, and R2F-26 are in `plans/design-audit-2026-10-15.md`. DESIGN.md decides: section 8 (read-only), section 13 (states), section 4 (sentences and figures), section 2 (copy), and owner decision 4 for estimates.

## Decisions

- A repayment is not a payment. A member row that shows a settlement says "paid back".
- A difference never mixes gross and net. The job detail lists Gross estimate, Deductions, Net estimate, Recorded receipts, and Still to receive.
- Dates show in the app format (`budDate` or the shared date helper), never ISO.
- Forms use grouped cell rows with a trailing menu or picker. Optional fields sit under "More options". A field that cannot apply to the pay basis or the state is not shown.
- Sample data that a state needs sits in the fixture with RU names, so the state renders without a script. Each new row is listed in the handoff.

## Risks

Other lanes edit the same HTML file. Edits stay inside the code of these flows and their fixture rows. Browser layout is checked with the render harness under `motion=reduced`; native checks are unrun.
