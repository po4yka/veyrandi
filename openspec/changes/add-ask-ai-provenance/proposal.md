# Proposal

## Why

An Ask AI answer is validated against the ledger, and a corrected claim is shown as corrected, but that fact is hidden behind the Details toggle and the provisional Draft label disappears without a visible counterpart. The audit of 2026-10-17 (`plans/design-audit-2026-10-17-ai-voice.md`, AV-05) found that the product's strongest trust signal is invisible at the moment it matters.

## What Changes

- Every answer with a claim ends with a provenance footer: what was checked (the record count), whether a claim was corrected, and the route that answered (On this iPhone, or the cloud recipient).
- The footer carries a checkmark that draws once when the answer first appears, in the motion of the Confirmed save state, and stays static afterwards and under Reduce Motion.
- Hidden mode keeps the footer with its counts. An answer without a claim shows no footer.
- Keep the animation state separate from answer data so rendering and history restore preserve the same result.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `development-workflow`: adds the requirement that the Ask AI answer of the root mockup states its provenance in one line.

## Impact

Only `docs/design/mockups/root-screens.html` (the answer section and two messages, EN and RU), the root handoff, and `tools/tests/`. No Swift source, dependency, provider, ledger rule, or color token changes. Native work on the answer view is proposed in the handoff, not performed. No commit or publication is included in the change itself.
