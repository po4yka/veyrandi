# Design

## Context

See proposal.md. The answer section (`anAiAnswer`) already holds the validated claims, the warnings, the Details toggle, and behind it the source line, the model identity, and the cutoff. The result object carries the record count and the route. The Confirmed save state already has a once-drawn checkmark (`.rec-check path` with the `rec-draw` keyframes and a Reduce Motion rule).

## Decisions

- **One line, no new sheet.** The footer is a paragraph with the check glyph and one message. The Details toggle keeps the long form (source, identity, cutoff, coverage). Alternative rejected: a second card.
- **Draw once per answer, not per render.** UI state records each shown answer ID. Rendering never changes the answer or its retained history snapshot. The first render adds the `draw` class; later renders, including hidden mode and language changes, do not. Reduce Motion uses the existing media rule extended to the footer.
- **Route words.** The device route says "On this iPhone" (existing string); a cloud route names its recipient from the existing recipient table; the Off route has no run and no footer.

## Public test boundaries

Rendered markup through the Node harness: the footer text, role, order, the draw class on the first render only, hidden mode, a corrected claim, a cloud route, an empty scope, and Russian.

## Risks / Trade-offs

- [The footer repeats the source line behind Details] → accepted; the source line keeps its sentence about no provider answer, the footer is the glanceable form.
