# Separate Capital mockup snapshot targets

## Why

Independent rendered review confirmed three intersecting pairs of 44-point RU Capital snapshot targets in each appearance. Each target dispatches its own date; no nearest-point policy resolves shared hit area.

## What Changes

- Separate only colliding transparent hit regions while retaining every snapshot mark at its original date/value coordinate.
- Keep 44-point targets, original point containment, exact labels, routes, keyboard activation, financial values and hidden/partial states.
- Let decorative axis date text pass pointer input to the dated targets, without hiding or moving any label.
- Add focused public DOM regressions; retain browser and native acceptance as separate checks.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `test-validation`: Capital mockup snapshot target geometry and preserved interaction evidence.

## Impact

Only root-screens.html Capital hit geometry, its focused test and this change. No dependencies or native Swift changes.
