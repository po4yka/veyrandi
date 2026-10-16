# Give each shared space its own work-time comparison and purchase decisions

## Why

The privacy fix of 2026-10-15 removed Personal content from the Analytics of shared spaces. That also removed the only entry to the work-time comparison (the Laptop plan card) and the purchase routes (Reviews to answer, Purchase patterns) from those spaces. The owner decided on 2026-10-16 that each space has its own entry to both: the comparison with a cost that comes from the space's own plans, and purchase decisions that count only the space's own plans and records (DESIGN.md section 7, `docs/product-decisions.md`).

## What Changes

- Planning of every space other than Personal shows a "Work-time comparison" row and a "Purchase decisions" row, also when the space has no plans.
- `wbDefault()` makes the fixture cost (the Laptop plan, 1,600) Personal only. A shared space defaults to its first priced purchase plan, or to no cost, and the page asks the person to choose a cost. The cost list offers the own plans and records, never the Laptop plan.
- The comparison page and its inputs sheet say in one line that the comparison uses the viewing person's own jobs and pay. A Viewer keeps the read-only state.
- Analytics of every space shows "Reviews to answer" and "Purchase patterns" again, over the data of that space only.
- DESIGN.md section 7 records both decisions (2026-10-16). `docs/product-decisions.md` already says that wait tiers are editable per space and needs no change.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None. The change applies the owner decisions to the root mockup and to DESIGN.md. It changes no production or workflow contract; skip_specs applies.

## Impact

`docs/design/mockups/root-screens.html` (the comparison lane and the purchase routes), its handoff, DESIGN.md section 7, one new test module, two updated test lists, and this change. No Swift, provider, database, or dependency change. Personal is unchanged.
