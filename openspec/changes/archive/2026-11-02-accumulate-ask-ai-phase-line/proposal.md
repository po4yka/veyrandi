# Proposal

## Why

An Ask AI run has four phases (preparing, sending, generating, validating), but the progress row shows only the current one. The validation phase is the step that makes Ask AI different from a chat box, and it reads like any other spinner moment. The audit of 2026-10-17 (`plans/design-audit-2026-10-17-ai-voice.md`, AV-06) asks the second line of the row to gather what was established so far.

## What Changes

- The second line of the progress row of the root mockup accumulates: "Read 23 records", then "Read 23 records · Sent to OpenAI" on a cloud route once the request was sent, then "Read 23 records · Sent to OpenAI · Checking 2 amounts" while the numbers are validated. The device route has no "Sent" part.
- The number in "Checking" is the count of claims that carry an amount. A scope without a claim shows no "Checking" part.
- The first line (the phase text), the orb, and the Cancel control stay as they are.
- The provisional Draft, not checked sentence keeps its thin Draft tag while the run generates and validates. When the answer is delivered, the provenance footer ("Checked against …") replaces it, and no Draft tag remains.
- No typing animation, reveal, or stagger.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `development-workflow`: adds the requirement that the Ask AI progress row of the root mockup gathers what was established.

## Impact

Only `docs/design/mockups/root-screens.html` (one helper, three messages in EN and RU, and one call in the progress row), the root handoff, and `tools/tests/`. Two existing expectations change on purpose: the first part of the line is now past tense ("Read" instead of "Reading"). No Swift source, dependency, provider, ledger rule, or color token changes. Native work is proposed in the handoff, not performed. No commit or publication is included in the change itself.
