# Fix design audit card catalogs

## Why

The 2026-10-14 design audit (`plans/design-audit-2026-10-14.md`, section "Card catalogs") found that the two card catalogs, `difference-card.html` and `card-use-cases.html`, do not draw the root screens the way the root mockup does. The lead header, the Planning and Capital cards, the summary sentence connector, and the estimate marks differ from the root. The boards also use fixtures that contradict each other and the root.

## What Changes

- Draw the lead header (large title, space subtitle, period stepper or as-of date) and the default first board like the root Overview.
- Draw the Planning and Capital cards like the root, with the owner decisions of 2026-10-14 for estimate marks, the summary sentence connector, percents, and copy.
- Give both catalogs one shared fixture that matches the root fixture, and add a test that checks every board against it.
- Fix the layout, localization, target-size, contrast, copy, and review-layer findings CC-04 to CC-20.
- Update the notes panel (the native handoff) of each catalog with a dated 2026-10-14 section.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None. The change applies existing DESIGN.md rules and owner decisions to two review artifacts. It changes no production or workflow contract, so skip_specs applies.

## Impact

Only `docs/design/mockups/difference-card.html`, `docs/design/mockups/card-use-cases.html`, their tests in `tools/tests/`, and this change. No Swift, project graph, dependency, or DESIGN.md edit. Hand-offs to other owners are listed in `evidence.md`.
