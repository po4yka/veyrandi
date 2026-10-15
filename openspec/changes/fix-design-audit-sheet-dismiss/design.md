# Design

## Context

A form sheet has a leading Cancel and a confirm action. Native iOS shows no extra close button next to Cancel. A read-only sheet has no Cancel and keeps the close button. Escape and a tap on the backdrop already dismiss through the sheet: the backdrop runs the Cancel action, and Escape runs `closeSheet()`, which each form lane wraps to ask for a discard when the draft changed.

## Decisions

- The shell decides, not each sheet: a sheet with `nav.left` and no `nav.right` leaves the trailing slot empty. A sheet with Cancel and Done keeps Done. A pushed level keeps Back and the close button. `nav.noClose` becomes unused and is removed.
- The confirm action of these sheets stays in the body footer where it is today. Moving it into the navigation bar is a separate layout change and is not part of this fix.
- Separators of `capLine`: each item after the first carries its separator in a margin to its left, and the caption clips that margin. An item that starts a line has its separator outside the clip, so no line starts with a dot (DESIGN.md section 4, Localization). An item that follows another on the same line shows the separator before it, so no line ends with a dot. The text content of the caption is unchanged.

## Risks / Trade-offs

Tests that read the markup of `capLine` change with it. Layout is checked in headless Chrome renders. VoiceOver and native checks stay unrun. Hand-written dotted captions (not built by `capLine`) are not changed.
