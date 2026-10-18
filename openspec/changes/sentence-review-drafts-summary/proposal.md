# Proposal

## Why

The Review drafts sheet after Analyze opens with a bold header, "Found 2 items in your text". It is the one place in the AI flow that does not use the summary sentence style of DESIGN.md section 4, and a count says little about what the person is about to save. The audit of 2026-10-17 (`plans/design-audit-2026-10-17-ai-voice.md`, AV-21) asked for a sentence that names the items, and for the From quote highlight to share the tint of the selected card ring.

## What Changes

- The summary of the review becomes one sentence: data spans (names and amounts) in the label color, connective words in the secondary color, and one category chip when every item shares the category. Example: "Two expenses: coffee €4.50 and lunch €12.00, both Eating out."
- Up to three items are named with their amounts. More than three give the count, two names, and the rest ("5 items: coffee, taxi, and 3 more."), with no amounts. A card that needs a decision is counted but shows no amount. Hidden mode shows no amounts.
- A span that was not understood follows as a second short sentence ("1 not understood.").
- The legend line and the Selected row stay. The From quote highlight on each card keeps its place and uses a light fill of the tint (14 percent), the color of the selected card ring, with the label color for the text.
- The cards have no stagger and no reveal.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `development-workflow`: adds the requirement that the review summary of the root mockup is a summary sentence and that the From quote takes the ring tint.

## Impact

Only `docs/design/mockups/root-screens.html` (the review body, messages EN and RU, styles), the root handoff, and `tools/tests/`. No Swift source, dependency, provider, ledger rule, or color token changes. The message `recFound` is removed because nothing uses it. No commit or publication is included in the change itself.
