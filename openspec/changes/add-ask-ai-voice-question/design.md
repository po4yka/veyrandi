# Design

## Context

See proposal.md. The Voice sheet is one sheet object (`REC.ai`, `source: 'voice'`) with the phases voice, text, run, and review. The Ask AI page has one entry for a question, `aitStart(text, el, typed)`, which handles readiness, the Review request of a cloud route, and the run.

## Decisions

- **A flag on the AI sheet object, not a new method.** `REC.ai.ask` is true when the sheet was opened from the composer. The voice phase and the text phase read it for the title, the dock, the Saves to line, and the maxlength. Alternative rejected: a new method id in the Add chooser (a question is not an entry method, and the contracts define Voice as an entry method only).
- **Ask is a separate action.** `rec-ask` validates like Analyze, discards the sheet object, closes the sheet, and calls `aitStart(text, el, true)`. The Review request, readiness, and the run stay in one place.
- **Discard.** Close or Back with a transcript uses the existing "Discard this text?" question, unchanged. A new question for a spoken question would add copy for no gain.
- **Unavailable.** The microphone opens the existing explanation (`recWhyBody`). In question mode the explanation shows only the fixes: the group "Other ways to add" is about records and is dropped, and "Type instead" closes the sheet and focuses the composer.
- **Length.** The transcript field takes 200 characters in question mode, the maxlength of the composer, so a spoken question cannot exceed what a typed one can.

## Public test boundaries

Rendered markup and events through the Node harness: the button and its name, the sheet title and dock, the absent Saves to line, the question bubble and the run after Ask, the Review request of a cloud route, the denied state, the Off route, hidden mode, and Russian.

## Risks / Trade-offs

- [The heard marks are shown in question mode] → accepted; they are the same device-route stage as Voice (owner decision 2026-10-17), and the dock does not count them.
- [Native speech capture has a different permission surface] → the native candidate reuses the Voice capture and is proposed in the handoff, not built here.
