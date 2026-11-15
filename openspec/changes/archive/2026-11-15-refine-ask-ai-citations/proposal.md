# Proposal

## Why

The Ask AI answer card of the root mockup repeats the "Housing 54.60%" share strip and its caption from the Analytics screen behind the page, and each claim ends with a numbered 20 pt grey disc that looks like a footnote and opens a separate Evidence sheet. The audit of 2026-10-17 (`plans/design-audit-2026-10-17-ai-voice.md`, AV-07 and AV-08) asks for an answer that leads with its sentences, and for citations in the sticker language of the app that show the source rows without leaving the card.

## What Changes

- The answer card no longer opens with the share strip. The strip and its caption lead the Evidence sheet of the category claim only. The Evidence sheets of the other claims have no strip.
- Each claim ends with a citation chip in the restrained sticker style. The category claim takes the identity color of its category. Every other claim takes the neutral tone. The visible text is the citation number. The accessible name stays "Evidence: <claim text>".
- A tap on the chip opens the top three source rows of its claim under the claim, with a "Show all {count}" button that opens the existing Evidence sheet. A second tap closes the rows. Each claim opens on its own.
- The open state lives in the Ask AI state, not in the result. It resets when a new answer arrives.
- Hidden mode keeps its rule: no strip, no chip, and no rows.
- New text: "Show all {count}" in English and Russian.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `development-workflow`: adds the requirement that the Ask AI answer of the root mockup cites its claims with chips and keeps the share strip in the Evidence of the category claim.

## Impact

Only `docs/design/mockups/root-screens.html` (the answer section, the Evidence body, the citation action, one message), the root handoff, and `tools/tests/`. The citation action changes from `aie-evidence:<claim>` to `aie-cite:<claim>`; the Show all button takes `aie-evidence:<claim>`. Tests that opened the sheet from the citation now open the rows first. No Swift source, dependency, provider, ledger rule, or color token changes. Native work is proposed in the handoff, not performed. No commit or publication is included in the change itself.
