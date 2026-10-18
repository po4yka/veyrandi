# Design

## Context

`recRunBody` draws the Text card run with the breathing orb and hands a receipt or file run to `recRxRunBody`, which draws the searching orb. `orbTarget` keeps one orb active (AV-01): the canvas of the open sheet first, else the page canvas, which waits while a sheet covers it. The catalog `motion-effects.html` draws the sweep as a 24 pt band in the label color at 12 percent that crosses the document in 1.2 s and repeats, static at 40 percent with Reduce Motion.

## Decisions

- The document run body shows the document itself: the receipt sketch of the sample for a receipt, and a document card with the file name for a file, inside a clipped box that holds the band. The band is a decorative element (`aria-hidden`); the status row and Stop carry the meaning.
- The band is started after render by `recSweepMount`, next to the orb player mount, through `moAnimate`-style WAAPI registration in `MO.running`, so `moCancel()` at the next render stops it; the outcome and Stop render, so no extra teardown exists. With Reduce Motion the mount writes the static 40 percent position and starts nothing.
- A document run has no orb canvas, so `orbTarget` keeps waiting on the page canvas while the sheet is open; one indicator stays visible.
- Text and Voice are unchanged.
- `--mo-scan-cycle:1.2s` and `--mo-ease-scan:linear` are processing tokens on `:root`. They do not change the transition duration tokens. The standalone upcoming calendar mirrors the complete root motion-token set under its existing shared-token contract, including these unused processing values. `recSweepMount` reads both through `moMs` and `moVar`; it does not repeat a duration or curve literal in JavaScript. Browser tests change the two CSS values and inspect the real animation timing, then verify cancellation and Reduce Motion.

## Risks / Trade-offs

- The band loops in the browser as a WAAPI animation; the native build uses `colorEffect` with a `TimelineView` time argument, as the catalog handoff states. The mockup makes no native claim.
