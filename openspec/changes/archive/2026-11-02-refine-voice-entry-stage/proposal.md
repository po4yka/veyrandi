# Proposal

## Why

The Voice sheet shows two Start controls (a large tinted disc and the docked Start), a stopwatch-style timer between the disc and the transcript, an idle caption that repeats the dock, and a live transcript that shows nothing of what the iPhone heard, so Analyze feels like a leap. The audit of 2026-10-17 (`plans/design-audit-2026-10-17-ai-voice.md`, AV-15, AV-17, AV-18) asked for a stage, heard highlights, and captions. The owner selected the implementation on 2026-10-17, with the heard highlights on the device route only.

## What Changes

- The disc is a stage, not a control: it holds the microphone when idle and the listening orb while listening; Start and Stop stay in the dock, where Save and Analyze are.
- The idle caption says what to say ("Say what you paid, when, and how much"); the timer is a small caption under the stage.
- While listening on the device route, the live transcript marks candidate amounts and date words as heard, with no card and no claim; on Stop the docked Analyze counts what it will review ("Analyze · 2 heard"). A cloud route shows plain text and the plain Analyze.
- Hidden mode keeps the masked transcript without marks and keeps the count.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `development-workflow`: adds the requirement that the Voice sheet of the root mockup is a stage with heard highlights on the device route.

## Impact

Only `docs/design/mockups/root-screens.html` (the Voice body, the transcript dock, messages EN and RU, styles), the root handoff, and `tools/tests/`. No Swift source, dependency, provider, ledger rule, or color token changes. No commit or publication is included in the change itself.
