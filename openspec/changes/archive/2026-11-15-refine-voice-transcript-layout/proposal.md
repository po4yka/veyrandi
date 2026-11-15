# Proposal

## Why

After Stop, the Voice sheet of the root mockup stacks four similar elements under the transcript: the Record again capsule, the data-path line, a Change route capsule, and the Saves to line. Two grey capsules with the same shape compete with the caption and with the dock. The audit of 2026-10-17 (`plans/design-audit-2026-10-17-ai-voice.md`, AV-19) asked for one trailing control in a field header and one caption under the field.

## What Changes

- In the Voice transcript phase (the entry mode and the question mode of the Ask AI composer), a header row sits above the field: the label "Transcript" (RU «Расшифровка») at the left and the Record again text button at the right, in the tint color, 44 pt tall, with the same action as before.
- The data-path line is the one caption under the field, with its subject glyph (the lock on the device route, the arrow to a recipient). The Change route button is removed from under the field in this phase. Change route stays in the explanation of an unavailable method and in Settings.
- The Saves to line stays the last caption in the entry mode; the question mode has none, as before.
- The Text card, the idle Voice stage, hidden mode, and the Analyze count do not change.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `development-workflow`: adds the requirement that the Voice transcript phase of the root mockup has a header row and one data-path caption.

## Impact

Only `docs/design/mockups/root-screens.html` (the transcript body, one RU string, styles), the root handoff, and `tools/tests/`. No Swift source, dependency, provider, ledger rule, or color token changes. No commit or publication is included in the change itself.
