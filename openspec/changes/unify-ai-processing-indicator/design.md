# Design

## Context

See proposal.md, Why. The root mockup already embeds the pinned Thinking Orbs engine and a browser adapter (`thinking-orbs-player.js`), wired in `render()` to the first `[data-thinking-orb]` canvas and made inactive while a sheet is open. The Text card and capture runs draw `.rec-bar`; Voice listening draws `.rec-disc.live` with the `waveform` glyph and the `rec-pulse` keyframes. DESIGN.md section 10 forbids an indicator that measures progress and asks for a static frame under Reduce Motion. The native counterpart, `ThinkingOrb(state:size:isActive:)`, draws in `.primary` with `OrbContrast`.

## Goals / Non-Goals

Goals: one indicator component in the mockup for every AI run; a level input for listening; surface ink for the marks; the engine untouched. Non-goals: the Voice stage, captions, and heard highlights (AV-15, AV-17, AV-18 of the audit), any native code, any color token change, the Ask AI phase text.

## Decisions

- **Tint through the adapter, not the engine.** The engine's `MODE_DRAWS` does not pass a tint to its paint functions, and the vendored file is hash-checked. The adapter reads the canvas's computed `color` and, after each frame, fills the canvas with `source-atop` compositing so that every mark takes that color at its own alpha. CSS sets `color: var(--ink)` on run canvases; the Voice disc already sets `color: var(--on-tint)`. Alternative rejected: a patched engine copy (breaks the provenance check). Known ceiling: the grey depth ramp of the engine becomes a single ink; depth stays in the alpha.
- **Level as a callback.** The adapter accepts `level: () => number` (0 to 1) and scales the frame about its center by up to 10 percent. The Voice sheet records the time of the last revealed word and returns a level that decays over 600 ms. Native: the speech capture level from the `ios-speech` session drives the same scale. Alternative rejected: changing the engine speed (not visible as "the voice").
- **Canvas selection.** `render()` prefers a canvas inside the open dialog, else the page canvas; the player is active for a dialog canvas, or for a page canvas when no sheet, menu, lock, or setup is open. One player at a time; the previous one disposes when its canvas leaves the document.
- **Markup.** The runs use the same canvas markup as the Ask AI progress row (64 preset shown at 36 pt; the disc shows it at 64 pt). The `reading` state is `breathing`; receipt and file reading use `searching`; Voice uses `listening`.

## Public test boundaries

- Rendered markup through the Node mockup harness: the run bodies, the disc, the attributes, and the absence of `.rec-bar` and the `waveform` glyph.
- The adapter lifecycle harness (`orb_player_runtime.cjs`): tint compositing and the level scale, with the existing visibility, pause, and Reduce Motion checks.
- Browser render of the three runs in light and dark, L and xxL, with and without Reduce Motion, recorded in the handoff.

## Risks / Trade-offs

- [Flattened depth ramp with `source-atop`] → accepted; the alpha ramp stays, and the native orb already draws one color.
- [A second canvas on the page while a sheet is open] → the page player goes inactive; the dialog canvas wins.
- [Harness stubs lack `fillRect` and `globalCompositeOperation`] → the lifecycle harness stub grows those members and asserts them.
