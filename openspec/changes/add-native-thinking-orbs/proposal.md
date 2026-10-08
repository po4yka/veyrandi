# Native processing indicators

## Why

The app needs a native, reusable indicator for active processing before AI screens arrive.
The owner selected nine particle motion patterns, implemented independently in SwiftUI.

## What Changes

- Add nine deterministic orb patterns at 20 and 64 points, with lifecycle-aware playback.
- Add an accessible localized status row and optional caller-owned cancellation.
- Add previews, a DEBUG-only native gallery, motion tests, and image comparisons.
- Permit processing loops in DESIGN.md only during active work.

## Capabilities

### New Capabilities

- `processing-indicators`: Native processing graphics, playback, status semantics, and development inspection.

### Modified Capabilities

None. The existing Home and Difference card contracts stay unchanged.

## Impact

VeyrandiUI, the DEBUG app entry, test targets and inventories, DESIGN.md, and testing documentation.
No new dependency, upstream source, provider integration, financial behavior, persistence, or migration.
Acceptance requires observed TDD, native inspection, reviewed snapshots, repository checks, analysis,
and the full Simulator gate. No commit or external publication is authorized.
