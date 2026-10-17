# Design

## Context

Design read: Capital net worth history for reviewing exact dated snapshots; mode Preserve. DESIGN.md section 5 requires date-proportional history and list access. Independent Header round 2 retained RU radius-22 pairs at 42.656–42.950 points. The chart already exposes per-date pointer and keyboard commands; overlap is not an intentional nearest-point policy.

## Goals / Non-Goals

Keep the financial plot, axes, dates, amounts, colors, range controls, point count and navigation unchanged. Separate transparent controls and keep every plotted mark inside its own minimum-44 target. Do not add scrolling plots, change chart data, shrink controls, hide dates or filter audit findings.

## Decisions

Use a small ordered geometry helper. Keep each hit circle's vertical coordinate. Move its horizontal center right only as far as prior intersecting circles require, rounded outward at the existing tenth-point coordinate precision. A small rounding clearance prevents intersection after SVG serialization. The known seven-snapshot and recent-range fixtures must keep each entire visible point inside its target. Preserve the visual focus/selection disc at the original data coordinate independently from the transparent hit region.

The public boundary is actual generated SVG and dispatched DOM events through mockup_runtime.cjs, not a private-helper-only test. Check EN/RU, normal/larger text, light/dark and both covered ranges. Assert circle separation and containment independently with Euclidean geometry; preserve exact snapshot labels and pointer/keyboard destinations. Existing Capital regressions retain financial/layer/hidden/partial checks.

## Risks / Trade-offs

- Minimal DOM does not measure CSS pixels or browser hit resolution. Parent must render the changed states with the pinned browser and retain raw audits before visual acceptance.
- Ordered hit geometry is limited to the mockup's existing synthetic snapshot sets. Point-containment regressions must fail if a future denser fixture cannot fit rather than accepting an unreachable plotted point.
- Bounding-box audits can still flag disjoint circles. Retain all raw findings and qualify actual circle geometry separately; add no audit exception.
- Native selection/VoiceOver and the existing unrelated native contrast findings remain unqualified.

## Rendered boundary correction

The first real48-state browser batch measured43 states and retained five settlement failures. Its center and original-mark ownership checks passed, but54 interior radial samples across31 measured states hit date-axis `text.lbl` nodes instead of the dated target. Those dates are emitted after the target groups and are not commands. Keep their coordinates, visible text and accessibility unchanged; set only the decorative axis text to `pointer-events="none"` so the underlying dated circles receive input. The new browser probe must assert all eight interior radial samples, rather than treating these samples as diagnostic-only. The original failed batch stays immutable. The unrelated pending avatar visibility transition remains a render-clock qualification gap; do not change application motion to make the capture pass.
