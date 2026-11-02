# Proposal

## Why

DESIGN.md section 10 names one set of motion tokens, and the root mockup holds them as `--mo-*` properties. The native build holds its only copies in `NativeOverviewMotion` inside the Overview chart file and as a literal in the Difference card. The owner decided on 2026-10-17 that one shared Motion namespace comes before any shader effect is ported.

## What Changes

- Add `Motion` to VeyrandiUI: the section 10 durations (fast, short, medium, long, reduced, stagger), the settle curve, the select bounce, a `settle(_:)` animation builder, and the `fade` animation.
- Remove `NativeOverviewMotion`; the Overview daily chart, the Cash flow block, and the Difference card read `Motion`. No compatibility alias (pre-release policy).
- Add `MotionTokenTests` to VeyrandiMotionTests.

## Capabilities

### New Capabilities

- `motion-system`: the native build reads the section 10 motion tokens from one namespace.

## Impact

VeyrandiUI source and its tests. The Difference card show fade changes its curve from ease-in to ease-in-out at the same 0.2 s; no other timing changes. No schema, dependency, or app target change. No commit or publication is included.
