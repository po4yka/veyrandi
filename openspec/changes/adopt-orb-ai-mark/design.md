# Design

## Context

See proposal.md. The orb player animates one canvas at a time (`orbTarget`). A mark is a paused frame, so it must not join that selection: it uses its own attribute (`data-orb-mark`) and a one-frame draw helper in the adapter source, run for every mark canvas after each render. The helper draws the `working` 20 preset at its representative time and composites the canvas's computed color, as the player does. Where the engine is absent (the Node harness), the canvas stays empty.

## Decisions

- **A paused frame, not a second drawing.** Alternative rejected: an inline SVG approximation of the orb, which would be a second picture of the same thing. Native: a `ThinkingOrb(state: .working, size: .inline, isActive: false)` as the toolbar label image.
- **Subject glyphs on the data-path lines.** The line says where data goes; the lock says "stays here", the outward arrow says "goes to a named recipient". The existing SF table has both.
- **The Norn companion is not the mark.** The owner direction of 2026-10-16 limits it to illustration with adjacent text.

## Public test boundaries

Rendered markup through the Node harness: the mark canvases in the toolbar and the Settings rows, the accessible name, the data-path glyph paths on the device and a cloud route, and the absence of the sparkle in the source. The lifecycle harness: the mark helper draws one frame with the tint composite.

## Risks / Trade-offs

- [A 20 pt orb frame reads faint next to a 15 pt label] → the mark draws in the surface ink at full alpha through the composite; checked in the browser.
