# Design

## Context

See proposal.md. UI is a SwiftUI shell and reusable Difference card; no AI conversation runtime exists.
The app targets iOS 26 and strict Swift 6. The owner selected independent source and recognizable
motion language. The October 8 follow-up requires the complete audited choreography,
with original Swift geometry and native tuning rather than copied upstream source.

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
  1/32 step share one path. This preserves drawing order while reducing repeated Canvas submissions.
  Overlapping marks inside one batch do not add their opacity. New particle roles must keep this behavior.
- Base opacity has a 0.2 floor so that stable inline marks remain visible. Increase Contrast
  maps base opacity into 0.55...1 and keeps its order. A separate visibility envelope for transient
  dots, path ghosts, edge lanes, and connections multiplies the mapped opacity; it permits continuous
  fades without changing the stable-mark contrast correction. The Canvas reads environment contrast.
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
  targets. Add sequence snapshots to the recording inventory. Update only reviewed processing-indicator
  references for the intentional motion changes; preserve Home and Difference card baselines.

## Risks / Trade-offs

- Original geometry does not promise pixel parity. Review all patterns at real size.
- Canvas has no per-mark accessibility. Status text and native Cancel supply semantics.
- Simulator timing does not prove device energy use. Record that remaining limitation.
- Motion-reference MCP servers are unavailable. The prior source/demo research supplies context;
  no upstream code, artwork, or tuning constants are copied.
- No schema or stored format changes occur; pre-release policy remains unchanged.

## Complete motion choreography

The reference is Libraries.dev at b7f44b8744f4e09ff088d824719636a513110e2a. It supplies
behavior evidence only. Reimplement each behavior using original deterministic Swift formulas
and native profiles. The approved frame-output seam remains OrbGeometry.frame(state:size:time:).
No production debug API, dependency, random seed, cursor gravity, shimmer text, or idle motion is added.

| State | Required motion layers |
| --- | --- |
| Working | Distinct orbit radii and planes, independent signed speeds and phases, faint path samples, strong active particles, slow assembly yaw |
| Searching | Pole-aware latitude sampling, yaw and oscillating tilt, front-gated traveling scan with radius and opacity emphasis |
| Solving | Deterministic XYZ quarter-turn sequence, eased moves and brief holds, active-band emphasis, reverse replay, solved rest, yaw and tilt |
| Listening | Two waves with different frequencies across latitude rings, radial deformation, crest size and opacity emphasis, yaw |
| Connecting | Independent smooth deterministic surface drift, proximity-selected edges with proximity/depth opacity, node pulses, surface packets with changing endpoints, yaw |
| Weaving | Three pole-to-pole helices, particle advection, radial over/under crossings, pole fades, faint sphere samples, yaw |
| Composing | Broad multi-lane great-circle ribbon, two traveling normal waves, sphere normalization, soft edge lanes, faint sphere samples, fixed orientation |
| Breathing | Face-on multi-lane band, two traveling radial waves with outward lobes and inward pinches, no ghost sphere or yaw, open dot spacing |
| Shaping | Circle/triangle/axis-aligned square, top-center path origin, formed-shape holds, short eased morphs, arc-length sampling of each blended path, small uniform pulse |

Each state has separate inline and regular timing, density, and radius profiles. Do not use a
universal speed increase. Use cached static samples and at most 256 dots and 64 lines per frame.
All projected coordinates and dot extents remain inside the canvas. Preserve base contrast floors
and use separate visibility envelopes for fading roles, without a bright endpoint pop.
Retain the existing lifecycle, rendering batches, merged depth order, phase reset, adaptive status
identity, and Release exclusion fixes. Work remains unrelated to financial progress or real audio.

Tests exercise output geometry over time: changing relative positions and topology, staged moves
and rest, pole density, scan size, wave variation, path spacing, and nonoverlap. Assertions must
reject the old simplified algorithms. Add deterministic phase sheets through the real renderer
and an internal fixed-frame drawing seam, without a new public component option. Review native
motion at both sizes on dedicated iPhone/iPad Simulators and retain lifecycle interaction tests.
Each verified implementation slice is committed and pushed to the existing PR.
