# Proposal

## Why

The Review request sheet of a cloud route is a sentence and fourteen key and value cells. What leaves the iPhone, the strongest privacy promise of the feature, is a scroll. The audit of 2026-10-17 (`plans/design-audit-2026-10-17-ai-voice.md`, AV-11) asked for a readable envelope at the top.

## What Changes

- The sheet opens with a data envelope: one sentence that names what goes to the recipient and that everything else stays on the iPhone; a two-column ledger of Sent and Not sent names with their counts; and one neutral track with an ink fill for the share of data kinds that are sent (the track and strip language of DESIGN.md).
- The detail groups (Where it goes, Question, Scope, Sent, Not sent, Cost), the route sentence, Choose another route, and the docked Send stay below, unchanged.
- Hidden mode keeps the names and the counts, as the groups do.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `development-workflow`: adds the requirement that the Review request sheet of the root mockup opens with a data envelope.

## Impact

Only `docs/design/mockups/root-screens.html` (the review body, one message EN and RU, and styles), the root handoff, and `tools/tests/`. No Swift source, dependency, provider, ledger rule, or color token changes. No commit or publication is included in the change itself.
