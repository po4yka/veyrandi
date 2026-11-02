# Proposal

## Why

The AI analysis route list hides readiness and cost in prose, and the AI change preview's Apply moment is static: the move sentence names only the target category as a chip, and a saved row shows the word Saved while its recomputed totals jump. The audit of 2026-10-17 (`plans/design-audit-2026-10-17-ai-voice.md`, AV-13, AV-14) asked for two short facts per route, a readiness orb on the device route, both category chips, rolling digits, and a once-drawn check.

## What Changes

- Each cloud route row of the AI analysis page shows two facts under its name: Recipient and Paid by. The On this device row shows the inline breathing orb when the model is ready and keeps its reason sentence when it is not.
- The change preview's move sentence shows both categories as chips. On Apply, a saved row draws its checkmark once (the Saved state's motion) and the changed digits of the recomputed totals roll (the Amount update rule); Reduce Motion shows the static results.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `development-workflow`: adds the requirement for the route facts and the Apply motion of the root mockup.

## Impact

Only `docs/design/mockups/root-screens.html` (the AI settings page, the preview body and its Apply motion, messages EN and RU, styles), the root handoff, and `tools/tests/`. No Swift source, dependency, provider, ledger rule, or color token changes. No commit or publication is included in the change itself.
