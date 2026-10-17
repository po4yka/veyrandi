# Design

## Context

See proposal.md. The Voice body (`recVoiceBody`) draws the disc as a hidden button with the microphone when idle and, since the orb change, the listening orb while listening; the transcript phase (`recTextBody`) shows the field, Record again, the data-path line, and the docked Analyze. The amount parser of the demo (`recParseAmount`) exists; the live transcript is patched word by word (`recVoiceAdvance`).

## Decisions

- **Stage, not button.** The disc loses its button role and action; the dock keeps Start and Stop. Alternative rejected: the disc as the one control (every method ends in the same dock as Save and Analyze; DESIGN.md section 6).
- **Heard marks are a pattern, not a parse.** A number token and a date word token get a `mark` element with a "heard" label while listening; the review step still decides. The device route gate is the owner decision: a cloud route sends text only after the review and shows nothing before Analyze.
- **The count is the number of amount tokens** in the final transcript, the same tokens the marks used.

## Public test boundaries

Rendered markup through the Node harness: the disc's element and attributes, the dock action, the captions, the marks after words arrive, the Analyze count after Stop, the cloud route without marks, hidden mode, and Russian.

## Risks / Trade-offs

- [A mark may highlight a number that is not an amount (a date's day)] → accepted; the mark says heard, the review decides.
