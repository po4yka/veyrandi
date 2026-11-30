# Proposal

## Why

The owner rejected the progress ring of a goal as a default mark that stands apart from the other Lumen marks, and selected Focus (2026-11-29): a bundle of threads that a glass lens gathers to one target point. The owner also selected the compact form Strip for the goal tile of the Overview, the film of the moment "goal reached" in the colors of the light of the page, and the neutral mood for a goal. The shared hero kit is in the tree, so the mark can go into the app.

## What Changes

- The goal tile of the Overview shows the goal mark in its compact form (Strip) in place of the progress ring. The mark is across the tile; the caption and the percent are in one row below it.
- The compact mark has no loop. It moves only with the entrance of the tile and with a change of the funded share.
- The goal page shows the goal mark in its large form with the percent, as the lead of the page, when the progress of the goal is complete.
- The goal page plays the moment "goal reached" one time when the funding of the person reaches the target and the funding surface closes: the light goes to the target point, a check replaces the percent, and one film pass of 1.5 s in the colors of the neutral light crosses the mark and the edge of the card. Each other cause shows the still reached state.
- **BREAKING** The progress ring of a goal, its trim geometry, and their tests are removed. No second path stays.
- The lab page `goal` of the Lumen lab is removed. Its math moves into production and out of the DEBUG condition.
- Not in this change: a compact form for a widget, the date of the reached state, and a goal mark on another surface.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `service-models`: the goal tile of the native Overview shows the compact goal mark; the rule that keeps incomplete progress open applies to the mark, and the mark has no loop.
- `planning-models`: the goal detail shows the goal mark, speaks its value, hides it with hidden amounts, and plays the moment "goal reached" only for the funding of the person.

## Impact

- `Sources/VeyrandiUI/DesignSystem`: new production files for the goal mark, its math, and its moment; `LumenTileRing.swift` and the five `LumenLabGoal*.swift` files are removed; `lumenGoalFilm` of `LumenEffects.metal` loses its spectral color.
- `Sources/VeyrandiUI/Overview`: `NativeOverviewTileChart.swift` and the chart row of `NativeOverviewTile.swift`; `OverviewChartGeometry.progressRingTrim` is removed.
- `Sources/VeyrandiUI/Planning`: `NativeGoalDetail.swift` gets the lead with the mark.
- `Sources/VeyrandiApplication`: the compact percent of a goal moves from the Overview projection to the goal evaluation, so that the tile and the page show one value.
- `Sources/VeyrandiUI/Planning`: the goal page scrolls to the lead before the moment.
- Tests: host tests of the mark math, snapshot cases of the two forms, and a UI test of the spoken value.
- Documents: sections 4, 5, 10, 11, and 12 of DESIGN.md, the Lumen foundation, the decision log, and the plan record of the Lumen elements.
- No new data access, permission, dependency, or stored format.
