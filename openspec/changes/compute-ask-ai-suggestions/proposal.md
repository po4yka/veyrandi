# Proposal

## Why

The idle Ask AI page shows two fixed suggestions at the top and an empty surface down to the composer. The suggestions do not change with the scope and do not use the sentence and chip language of the rest of the app. The audit of 2026-10-17 (`plans/design-audit-2026-10-17-ai-voice.md`, AV-04) found the page reads as a generic chat page rather than as Veyrandi.

## What Changes

- The idle page offers three questions computed from the facts of the current scope: the spend question, the largest category change of the week over week comparison (or the largest category when no comparison exists), and the monthly subscription cost. Each question is a sentence with one category chip where a category is named, and with its figure.
- The questions sit as one group directly above the composer, at the bottom of the page, where the thumb is.
- Hidden mode keeps the questions without their figures. Russian has its own sentences.
- The change request row ("Move the market record to Travel") stays as the entry to the change preview.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `development-workflow`: adds the requirement that the idle Ask AI page of the root mockup offers scope-computed questions above the composer.

## Impact

Only `docs/design/mockups/root-screens.html` (the idle suggestions, their messages EN and RU, and the group's layout), the root handoff, and `tools/tests/`. No Swift source, dependency, provider, ledger rule, or color token changes. No commit or publication is included in the change itself.
