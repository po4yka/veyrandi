# Proposal

## Why

After a run, the Ask AI page of the root mockup shows a grouped "Analysis runs" row between the conversation and the composer. The row looks like a settings row inside a chat and breaks the flow from the answer to the next question. The audit of 2026-10-17 (`plans/design-audit-2026-10-17-ai-voice.md`, AV-10) asks to move it out of the conversation.

## What Changes

- The "Analysis runs · N" entry becomes a tertiary text link in the lead of the Ask AI page, directly under the route line. It is 44 pt tall, has no fill, and opens the same runs page with the same action as the row did.
- The link shows only when at least one run exists, as the row did. N is the number of runs the person can see.
- The grouped row between the conversation and the composer is removed.
- The Settings AI page keeps its own "Analysis runs" row. It is not changed.
- English and Russian text: "Analysis runs · N" and "Запуски анализа · N".

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `development-workflow`: adds the requirement that the Ask AI page of the root mockup offers the runs page as a lead link and not as a row in the conversation.

## Impact

Only `docs/design/mockups/root-screens.html` (the link, one message EN and RU, one style rule), the root handoff, and `tools/tests/`. No Swift source, dependency, provider, ledger rule, or color token changes. No commit or publication is included in the change itself.
