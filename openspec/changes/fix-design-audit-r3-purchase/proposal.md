# Fix design audit round 3: purchase decisions and jobs

## Why

The round 3 audit (R3B) found that the purchase option, comparison, and plan pages and the job pages show figures without "≈", a unit, a direction, or the arithmetic of their basis, mix net and gross figures, and keep the waiting state after a decision. It also found wrong inline titles and back labels on pushed purchase pages.

## What Changes

- Option and comparison pages: "≈" on every estimated figure, the word Estimate once in the hero caption, signed basis rows, a stated direction ("costs more"), and one row for an unavailable earnings basis (R3B-03, R3B-04).
- Plan page: after a decision the outcome state shows (no clock, Wait block marked ended, Reopen and Buy now only); the review and the hub carry "≈" (R3B-08). Wait block labels carry units (R3B-18).
- Pushed pages name themselves in the inline title; `pd-records` names its source and returns to it; the hub hides Outcomes until a decision exists (R3B-10, R3B-11, R3B-12).
- Jobs: the receipt review shows the account and balance effect (R3B-05); work hours show a unit, "≈", the basis, and "Shown in money terms" (R3B-06); shift rows say hours and net (R3B-07); the RU job name is translated in the review (R3B-19).
- The Voice path sentence says each fact once (R3B-15).
- Seeded personal records carry their kind, so the business and purchase source pickers list them.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None. This change applies DESIGN.md sections 2, 4, and 7 and owner decisions 4 and 12 to the root mockup; skip_specs applies.

## Impact

`docs/design/mockups/root-screens.html`, its handoff, `tools/tests/test_root_mockup_audit_r3_purchase.py` and the tests it updates, and this change. No Swift behavior, dependency, or owner rule changes.
