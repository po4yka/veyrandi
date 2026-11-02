# Proposal

## Why

The investment contrast fixture derives expected position date from a fresh Date() after save and relaunch. An accepted position keeps its earlier date, so crossing midnight can fail exact glyph selection even when the app renders correctly.

## What Changes

- Capture the accepted position-date row label once before pixel measurement.
- Require its exact semantic prefix and nonempty date, then use that captured date for OCR.
- Keep every existing fact, viewport, appearance and 4.5 contrast assertion unchanged.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `test-validation`: Financial date contrast fixtures use the captured accepted source label, not a new wall clock.

## Impact

Only UITests/NativeInvestmentContrast.swift. No production behavior, graph, catalog, App or device change.
