# Design

## Current native layout

At compact vertical size with any Budget input focused, place the existing Done and Save commands once in the owning navigation bar. Omit the regular footer in that branch. At regular height, or after focus ends, use the stateless NativeBudgetInputFooter. Preserve the same Form, handlers, identifiers, Save predicate, raw input and FocusState. Both commands require complete targets of at least 44 by 44 points; compact labels retain intrinsic width with uncapped native text. Done uses one ordinary activation and changes no financial or draft state.

Keep the same Form inside ScrollViewReader with stable Name and outer money-row identities. Observe one rectangle signature derived from Form size and native safe-area insets. When it changes with an input focused, center that row through the existing proxy without animation or a focus write. The projection is observational only: do not apply its insets as padding or constraints. Excluding scroll offset prevents scrolling itself from being the observation trigger. Add no timer, task, delayed focus, device-specific offset or geometry state.

Money fields retain numbers-and-punctuation input and disable automatic word correction. This semantic setting does not guarantee the absence of a prediction panel on every OS. The active-row oracle reserves actual visible native prediction/accessory frames as well as navigation, commands and keyboard. Retain every raw frame and count nonempty window-intersecting obstructions regardless of hittability.

## Native measurement

Require the complete active Limit value and its visible label in the clear Form/window viewport, with exact raw input, keyboard focus, native actionability and no overlap with chrome or actions. Use the shared pixelFrame math, moved verbatim from ShellRenderedText to ShellTextReading, with actual captured-window scale for containment and intersections only. This removes unrepresented CGFloat drift without accepting one physical pixel of overflow. Raw point widths/heights must still meet 44; no epsilon or lower target floor is used. Retain the exact window capture and raw/pixel geometry. Existing native Done OCR must read the complete command after geometry succeeds.

## Arrange a later focus

After Done, an unfocused Form can have a row partly beneath its footer. Before the next real focus, revealLimit still requires complete field containment below navigation and above Save. Derive signed travel from viewport.midY minus field.midY and clamp to the actual touch span between 44-point edge insets. Do not use the old nearest-edge target or a 44-point minimum movement. If the field is not exposed by accessibility, retain the bounded forward search. Use slow native velocity and a 0.1-second terminal hold; keep the existing maximum of eight movements. Every actual movement retains before/after frames. No retry tap, idle override or predicate removal is permitted.

## Observed scope and open work

The retained public native red established hidden active input and later 36-point compact targets, incomplete largest labels and unrepresented boundary drift. FINAL18 then passed ordinary phone/M5 input, localized/cap validity, Save/edit, restored drafts and protected-name behavior, but its largest rotation failed before the second focus. NEXT critical passed the largest phone two-rotation journey and ordinary M5 journey, with both actual Done OCR and post-tap state checks. The centered next-focus helper moved the phone field into its viewport in one gesture. Native details and original pixels are recorded in evidence.md.

Those native results do not close full Budget contrast. The later selected e83dbaac source, after removing the rejected Detail wrapper, has independently passed repository checks, full compiler/semantic analysis and unsigned build. Earlier c0c347 evidence remains scoped to its own composition. Parent has reviewed the matching final handoff and scoped integration slice; source gates do not imply full app, VoiceOver or broader appearance acceptance. Keep historical attempts in evidence.md, not as alternative current designs. Production TDD applies to the public layout behavior; production TDD is not applicable to the test-only native positioning and capture-grid corrections.
