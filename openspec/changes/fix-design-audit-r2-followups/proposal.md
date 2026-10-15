# Fix design audit round 2: follow-ups

## Why

The round 2 fix lanes left four follow-ups in `docs/design/mockups/root-screens.html`. Content still overflows sideways at accessibility sizes (summary amounts, the Cash flow readout, ring tile text, period chevrons). A Russian sheet title hyphenates at AX5. The goal, debt, asset, business, and other life and capital forms still use the label-over-field builder while the purchase and job forms use the grouped `r2fFields` builder. The root handoff rows F-267 and F-268 still use the old screen names.

## What Changes

- AX3 and AX5: no sideways scroll on the five root screens, EN and RU, large and compact. Period chevrons get a 44 pt target.
- Sheet titles wrap between words and never inside a word; one word that does not fit shrinks to 0.7.
- All life and capital forms use the grouped form builder (label left, native menu or date picker right, optional fields under "More options").
- Old screen names in handoffs and docs move to "Shortcuts and Wallet", "Wait by price", and "Pay and saving".

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None. The change edits design artifacts only and applies DESIGN.md sections 4 and 11. It changes no production behavior or contract; skip_specs applies.

## Impact

`docs/design/mockups/root-screens.html`, its handoff, `docs/purchase-decisions/*.md`, `docs/features/**` (names only), tests under `tools/tests/`, and this change. DESIGN.md is not edited.
