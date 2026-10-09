# Native processing indicators

## Why

The app needs a native, reusable indicator for active processing before AI screens arrive.
The owner selected nine particle motion patterns, implemented independently in SwiftUI.
The October 8 motion audit found missing choreography, depth cues, and particle spacing.
The owner now requests all audit improvements and incremental commits and pushes to PR #7.

## What Changes

- Add nine deterministic orb patterns at 20 and 64 points, with lifecycle-aware playback.
- Complete independent orbital motion, multi-axis solving, traveling ring waves, changing networks,
  spherical braids and ribbons, radial band deformation, and evenly spaced shape morphs.
- Tune timing, density, depth, and particle roles per state and size. Add sequence-level evidence.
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
and the full Simulator gate. The owner authorizes commits and pushes of completed slices to PR #7;
merge, deployment, and distribution remain outside this change.
