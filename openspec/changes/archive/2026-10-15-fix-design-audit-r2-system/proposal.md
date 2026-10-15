# Fix design audit round 2: visual system

## Why

Round 2 of the design audit (`plans/design-audit-2026-10-15.md`, report R2S) found that tint text on the Increase Contrast fill is under 7:1, that the token matrix cannot see it, that the root mockup has no accessibility-size state, and that several system-level layout defects show at large text sizes (Add sheet tiles, hero fit, large titles). It also found a Transactions hit region over the search field (R2S-06, R2F-24), a tab bar whose selected item is only separated by color in Graphite (R2S-10), and two hidden-mode leaks in the upcoming calendar (R2S-04, R2S-05).

## What Changes

- Color system: darken the Increase Contrast light tints, lighten the Increase Contrast dark tints, raise the Increase Contrast secondary label alpha, add the selected-segment tokens `--seg-thumb` and `--seg-on`, and make the two gates (`tools/color_tokens.py --gate` and `token-matrix.py --gate`) compute every text token on `--fill` and `--fill2` under Increase Contrast, over the page, the lead sheet, and the elevated surface (R2S-01, R2S-03, R2S-09).
- Root mockup: add `size=ax3` and `size=ax5` (one `.app.a11y` scale; `.ax` is the chart axis), then fix the Add sheet tiles, the hero fit, and the large-title wrapping in real accessibility renders (R2S-11, R2S-02, R2S-07, R2S-08). Remove the space button hit region that overlaps the search field (R2S-06, R2F-24). Give the selected tab a second cue that does not depend on color (R2S-10).
- Upcoming calendar, hidden mode: say "Amounts are hidden" in cell and amount labels, and drop the largest-day fact (R2S-04, R2S-05).

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None. This change edits design artifacts, the color token source, and its gates. It changes no production behavior and no OpenSpec contract; skip_specs applies. The native color sets are regenerated from the token source.

## Impact

`docs/design/color-tokens.json`, `tools/color_tokens.py`, `.agents/skills/ios-html-mockup/scripts/token-matrix.py` and `skills-lock.json`, the generated regions of the six pages, `Sources/VeyrandiUI/Resources/Colors.xcassets`, `docs/design/mockups/root-screens.html`, `docs/design/mockups/upcoming-calendar.html`, their handoffs and tests. DESIGN.md is not edited: the new Increase Contrast tint and label alpha values need a DESIGN.md table update (hand-off in evidence.md).
