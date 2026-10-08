# Proposal

## Why

DESIGN.md §2 and §4 define the hero figure, the summary sentence with an inline chip, and the Overview Difference card. The [Difference card mockup](../../../../docs/design/mockups/difference-card.html) and the [card use cases mockup](../../../../docs/design/mockups/card-use-cases.html) show them in every state. `VeyrandiUI` has no native component for them yet, and every summary surface (Overview, Planning, Capital, trips, insights) needs these parts.

## What Changes

- Add a hero figure: Geist Bold tabular digits; the sign at the digit size; a smaller currency symbol in the caption color on the digit baseline; locale order; one line that shrinks as one unit; a hidden-mode placeholder.
- Add a summary sentence: one localized string for each sentence form, data spans in the label color, connective words in the secondary label color, and at most one chip (category, account, or trip) with the accepted fit rule.
- Add the Overview Difference card that composes them: a tappable region (hero, caption, sentence) and one optional resolving action, as a lead sheet and as a card in the page with a block header. It covers the Values, Estimate, Incomplete, Empty, Future, Error, and Loading states and hidden mode, in English and Russian. The screen keeps its title and period control.
- Add a context menu and custom accessibility actions for the secondary routes. The chip is not a control.
- Owner decisions of 2026-10-07: the sign uses the digit size; a tie for the largest share shows two plain names and no chip; chip glyphs for categories are Lucide icons converted to custom symbol templates, so they scale inline with the text; the Estimate state has no Info button (Conversion basis is a menu item and an accessibility action); the Incomplete sentence reads "no current rate for 1 record in GEL", so that no verb depends on the count.
- Update DESIGN.md §2 and §4, `docs/iconography.md`, and the two mockups to match these decisions.

## Capabilities

### New Capabilities

- `summary-card`: the hero figure, the summary sentence with its chip, and the Overview Difference card with its states, privacy, interaction, accessibility, and motion.

### Modified Capabilities

None. The `typography` requirements already cover the Geist faces; this change adjusts style sizes only.

## Impact

New views and a content model in `Sources/VeyrandiUI`, size changes to the display styles in `VeyrandiTypography`, a String Catalog for `VeyrandiUI`, a few Lucide custom symbols in an asset catalog, unit tests, and new snapshot references. No new dependency, data, permission, or entitlement. The card receives its values and returns user intents to its owner; no Overview screen, data read, or navigation destination is part of this change.
