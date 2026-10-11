# Proposal

## Why

The Places report on the root mockup shows the scoped expense by place on a map. The audit of 2026-10-11 found P1 defects in it:

- Refunds were left out of the place totals.
- Excluded records still counted.
- Places were matched by their name.
- A typed place could not get a map position.
- The location consent promised more privacy than the map and sharing give.

Core also has no contract for this report. A ledger event cannot name a place: `Place` is only a target of a context link. No report can group spending by place.

## What Changes

- A ledger event can carry an optional place reference in its annotations. The reference must be in the space of the event.
- Report rows carry the place of their event. A report can be grouped by place, with one group for each referenced place and one group for rows without a place. The group net spending is expenses minus refunds. Excluded events add nothing.
- Report group order includes place groups by id, with the absent key first.
- The root mockup applies the same rules:
  - Places are entities with an id. A record refers to a place by its id, so two places with one name stay separate.
  - The Location editor searches saved places and Apple Maps results, so the chosen place keeps its map position.
  - A typed name without a result is a place without a position.
  - The privacy text names Apple Maps and the members of a shared space.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `ledger-models`: an optional place reference on event annotations, and the reviewed draft place on accepted annotations.
- `capital-life-models`: report rows with a place, grouping by place, and the place group order.

## Impact

- VeyrandiCore: `LedgerEventAnnotations`, `DraftReviewDetails.annotations(applying:)`, `FinancialReportRow`, `FinancialReportGrouping`, and `FinancialReportGroupKey`, with Swift Testing coverage.
- Root mockup artifacts: the HTML file, its regression tests, the handoff, the design index, and DESIGN.md section 8.
- No change to persistence, sync, the Xcode graph, dependencies, or app screens. The Places screen, MapKit, and place search are not built natively in this change.
- Pre-release policy: the annotation shape changes directly, with no migration.
