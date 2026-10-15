# Design

## Context

Branch `integrate/design-audit-2` (main plus the decisions of 2026-10-15). Findings R2S-01 to R2S-11 and R2F-24 of the round 2 audit. The mockups are offline HTML artifacts, so production TDD is not applicable; the template tests (Node VM) and the color tooling tests are the red-green evidence, and renders cover layout.

## Decisions

**Increase Contrast text on fills (R2S-01, R2S-03, R2S-09).** DESIGN.md section 9 gives one floor table: label, secondary label, caption, and tint text on each surface and fill of the mode, 7:1 under Increase Contrast. The earlier gate skipped every text token but the label on an Increase Contrast fill, on the reading "tint text never sits on a fill under IC" (D11.2: a standalone text action drops its fill and draws a tint outline). The renders show tint capsules on the IC fill that still exist (the lead action, the page-list action), so the skip hid real failures. Decision: remove the skip in both gates and tune the values, not the capsules. The IC fill is rgba(120,120,128,.24) in light and .40 in dark, over the page, the lead sheet (`#F2F2F7`), and the elevated surface (`#2C2C2E`). The IC dark sheet row `#363638` carries no fill (`noFill` in the token source), so it is exempt for fills.

New values (contrast is the minimum over every fill and fill2 over the surfaces of the mode):

| Token | Old | New |
| --- | --- | --- |
| Slate tint icl / icd | `#254560` / `#C2E2FF` | `#213E56` (7.61) / `#D4EBFF` (7.19) |
| Sage tint icl / icd | `#244A45` / `#BEE8E2` | `#20433E` (7.43) / `#CFEEEA` (7.16) |
| Stone tint icl / icd | `#4E3F32` / `#EDDACA` | `#46392D` (7.62) / `#F3E6DB` (7.20) |
| Graphite tint icl / icd | `#424242` / `#DEDEDE` | `#3B3B3B` (7.66) / `#E8E8E8` (7.19) |
| `--label2` alpha icl / icd | .95 / .91 | .98 (7.14) / .98 (7.24) |

The icl tints are the values proposed by the audit. The icd tints and the label alphas follow from the same rule on the dark surfaces; a lower IC fill alpha was rejected because the system fill is measured, not chosen.

**Selected segment (R2S-03, R2S-09).** The thumb and its label become tokens: `--seg-thumb` (white; white at .26 in dark, one value for the page and the lead sheet) and `--seg-on` (black in light and in IC dark, white in dark). The old dark pair, white text on a white .26 to .30 thumb, was 4.78:1 under IC. The matrix gets a row for the thumb over `--fill2` (page) and `--fill` (lead sheet), and the tool gate checks the same pair on every surface.

**Matrix scope.** `token-matrix.py` computes all text tokens on `--fill` and `--fill2` in the IC columns over the page, the elevated surface, and the lead sheet; composites are rounded to 8-bit channels, as the browser and `color_tokens.py` do (an unrounded composite gave 4.48 where the real value is 4.51).

**Accessibility sizes (R2S-11).** `readHash` accepts `size=ax3` and `size=ax5`. An accessibility size keeps the xxL layout (`S.size` is `xxL`, class `xl`) and adds `S.ax` and the classes `a11y` and `ax3` or `ax5` on `.app`. The class is `a11y` because `.ax` is the chart axis. The tokens `--ax-body` (40, 53) and `--ax-title` (52, 60) hold the table of `visual-system.md`, as `card-use-cases.html` holds its AX3 values. The root artifact sets sizes per component, so `axScale()` multiplies each text size of the xxL layout by the ratio of the tokens after every render. Bar items keep their size. The later rules (R2S-02, R2S-07, R2S-08) are checked in real AX3 and AX5 renders.

**Hero and title fit (R2S-07, R2S-08).** `fitHeroes()` shrinks a hero as one unit (`zoom`) to 0.7, then puts the sign and currency on their own line and keeps shrinking the digits to the body size (DESIGN.md sections 2 and 11). `fitTitles()` lets a multi-word title wrap between words and ends one over-wide word in an ellipsis.

**Other findings.** Each is fixed as the audit proposes unless the findings table in evidence.md records a different choice and the reason.

## Risks

The icd tints move toward white; a tint close to the label color relies on the non-color cues of section 9 (capsule shape, chevron, underline), which the section already requires. Native color sets change with the token source.
