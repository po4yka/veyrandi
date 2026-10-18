# Proposal

## Why

The Ask AI composer is a text field with a send arrow. A question cannot be spoken, although the Voice sheet already has the stage, the transcript, the route rules, and the permission rules. The audit of 2026-10-17 (`plans/design-audit-2026-10-17-ai-voice.md`, AV-09) asked for a microphone in the composer. The owner approved the implementation on 2026-10-17.

## What Changes

- The Ask AI composer gets a microphone button before the send arrow (accessible name "Ask by voice", 44 pt target). It opens the existing Voice sheet in a question mode.
- In question mode the sheet title reads "Ask by voice", the docked action after Stop reads "Ask", and the sheet shows no "Saves to" line and no draft count. Ask closes the sheet and starts the question through `aitStart`, the one entry of a typed question. The cloud route then opens the Review request as usual; the device route runs.
- Availability follows `recMethodState('voice')`. An unavailable state shows the existing explanation with its fixes; the fix "Type instead" returns to the composer. The Off route hides the microphone together with the composer.
- Hidden mode keeps the masked transcript. The question bubble keeps replacing a typed amount with "Amounts are hidden".
- DESIGN.md section 7 records the owner decision.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `development-workflow`: adds the requirement that the Ask AI composer of the root mockup can take a spoken question through the Voice sheet.

## Impact

Only `docs/design/mockups/root-screens.html` (the composer, the Voice sheet in question mode, messages EN and RU, styles), the root handoff, DESIGN.md section 7 (one paragraph), and `tools/tests/`. No Swift source, dependency, provider, ledger rule, or color token changes. No commit or publication is included in the change itself.
