# Fix design audit round 3, shared spaces and sheets

## Why

Round 3 of the 2026-10-15 design audit (prefix R3B, data-filled flows) found that a shared space that holds records shows one list on Overview, Transactions, and Analytics, with no period, no scope line, and no day totals. Its Capital repeats a total and an action, the Members page shows "#1" in an invitation line, and its records do not say who added them. The Voice and Receipt sheets fill the large detent with a few rows, Voice keeps a live "Change route" link that loses the recording, and the first help line of the Life sheets is clipped.

## What Changes

- A space that holds records of its own (a shared space, or Personal after setup) builds Overview, Transactions, and Analytics with the same builders as Personal, over its own records. Blocks that need data the space does not have are absent.
- The fixture gets a seeded shared space, Family, with an account and seven records, so the state renders without a script.
- A record of a shared space names its author in the row and on the record page.
- Capital shows the total only from two accounts and one Add account action.
- The Members page names an invitation "Invitation 1" and drops "#1".
- Voice and the receipt picker, crop, and run keep their content height; Voice hides the path line and Change route while it listens.
- The first help line of a sheet is no longer pulled under the title.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None. The change applies DESIGN.md sections 3, 4, 6, 11, 12, and 13 to the root mockup. It changes no production or workflow contract; skip_specs applies.

## Impact

Only `docs/design/mockups/root-screens.html`, its handoff, test modules, and this change. No Swift, provider, database, or dependency change. Other lanes edit the same HTML file in parallel; this change keeps its edits to the named flows and fixture rows.
