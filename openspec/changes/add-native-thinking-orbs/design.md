# Design

## Context

See proposal.md. UI is a SwiftUI shell and reusable Difference card; no AI conversation runtime exists.
The app targets iOS 26 and strict Swift 6. The owner selected independent source and recognizable
motion language, not visual parity with another library.

## Goals / Non-Goals

Build a native UI foundation and development gallery. Do not add services, financial workflows,
public packages, persistence, gradients, or decorative idle loops.

## Decisions

- Keep views and internal renderer/playback subsystems in VeyrandiUI. Public view inputs are
  ThinkingOrbState, ThinkingOrbSize, isActive, and localized status text with optional onCancel.
- Canvas draws sorted particles and lines. Original parametric geometry uses cached circle/sphere
  samples. Inline and regular profiles have separate counts and radii. Avoid per-particle views.
- Use TimelineView at a 1/30 minimum interval. A value-based playback model accepts monotonic
  time, state, and eligibility. It accumulates only running time; state changes reset the phase.
  Reduce Motion selects a fixed 0.6-second frame without changing saved live time.
- Views own main-actor lifecycle state. Scene phase, appearance, scroll visibility, and caller
  activity determine eligibility. Covered workflows must set isActive false. Scroll visibility
  threshold is 0.1. No unstructured tasks or callbacks advance frames.
- The Canvas draws batches: consecutive marks of one kind whose opacity rounds to the same
  1/32 step share one path. Dense 64-point frames use about 20 fills instead of 96 to 192
  (Searching about 85). Overlapping marks inside one batch do not add their opacity.
- Drawn opacity has a 0.2 floor so that 1-point inline marks remain visible. Increase Contrast
  maps opacity into 0.55...1 and keeps its order. The Canvas reads the environment contrast.
- State changes are immediate. No cross-state interpolation or animated layout is added.
- Status uses a required LocalizedStringResource and system body type. One custom Layout places
  Cancel after the status when both fit on one line and below it otherwise; accessibility text
  always uses the vertical arrangement. One layout keeps one orb identity, so a layout change
  does not reset the phase.
  The icon is accessibility-hidden and never announces frames.
- A DEBUG-only app gallery uses synthetic state, native controls, and explicit outcome buttons.
  It uses verbatim English development text, so the shipped catalog holds only production
  strings (Cancel). Synthetic snapshot status text lives in the snapshot test bundle catalog.
  The ordinary Home remains the default. Previews do not depend on services.
- Public test boundaries: renderer frame output for state/size/time; playback update/elapsed
  output for lifecycle inputs; status view and native Cancel action. Internal subsystem types
  are tested with @testable, not their private helpers. Image tests render public views.
- Add VeyrandiMotionTests to both manifests and unit lane. Reuse existing UI, e2e, and snapshot
  targets. Add snapshot cases to the recording inventory without changing existing baselines.

## Risks / Trade-offs

- Original geometry does not promise pixel parity. Review all patterns at real size.
- Canvas has no per-mark accessibility. Status text and native Cancel supply semantics.
- Simulator timing does not prove device energy use. Record that remaining limitation.
- Motion-reference MCP servers are unavailable. The prior source/demo research supplies context;
  no upstream code, artwork, or tuning constants are copied.
- No schema or stored format changes occur; pre-release policy remains unchanged.
