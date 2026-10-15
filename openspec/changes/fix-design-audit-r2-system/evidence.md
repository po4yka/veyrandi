# Evidence

Production TDD is not applicable: the artifacts are offline HTML mockups and design tooling. Red-green evidence comes from the template tests and the color tooling tests; layout evidence comes from renders with the audit harness (`render.sh`, Chrome headless, virtual time), written to the ignored `.local-output/fix-r2-system/`.

## Findings

Entries are added with each commit.

### R2S-09, R2S-01, R2S-03: Increase Contrast text on fills and the selected segment (task 1.1)

- Red: `python3 -m unittest tools.tests.test_token_matrix` gave 4 failures (text on `--fill` in IC computed, `--fill2`, the lead sheet, the segment row) and `python3 -m unittest tools.tests.test_color_tokens.GateTests` gave 4 failures and 1 error (IC fill gate, IC tint and label2 below 7:1, the segment pair, the segment tokens) before the gates changed. `token-matrix.py --gate` on the unchanged root mockup, with the skip removed, gave 10 failures: `--label2` 6.64 and every tint 6.71 to 6.90 on `--fill` over the lead sheet (IC light), and `--label2` 6.50 and every tint 6.50 to 6.64 on `--fill` over the elevated surface (IC dark).
- Green: `test_token_matrix` 19 tests and `test_color_tokens` 28 tests pass; `python3 tools/color_tokens.py --check --gate` exits 0; `token-matrix.py --gate --fail-only` ends `Gate: 0 failure(s)` for root-screens, upcoming-calendar, widgets, card-use-cases, difference-card, and the design index (the last five warn only about unused tokens, as before). `tools/verify-skills.py` passes after the lock refresh (file sha and tree sha of `ios-html-mockup`). `test_color_asset_parity` passes with the regenerated color sets.
- Rendered check: a scratch copy of the root mockup where the Increase Contrast media query always applies (`@media all`) reproduced the audit values on the old file (Overview light: "Show days as a list" 6.83:1; Overview dark: "Over time" 4.78:1) and gave 0 text nodes under 7:1 on the new file for the five screens in Slate, Sage, Stone, and Graphite, light and dark (40 renders, `design-audit/r2s/cscan.js`, floor 7).
- Decision: the earlier gate skipped every text token but the label on an IC fill (D11.2: a standalone text action drops its fill under IC). The renders show tint capsules that still sit on the IC fill (the lead action, the page-list action), so both gates now compute them and the values were tuned (see design.md). The IC dark sheet row `#363638` carries no fill and is exempt (`noFill` in the token source). A composite is rounded to 8-bit channels in the matrix, as in the browser and in `color_tokens.py`; without it the normal dark tint on the elevated fill read 4.48 where the real value is 4.51.
- Not run: IC on the widgets and calendar renders (the gate covers their tokens), real `prefers-contrast` emulation, the native color sets in an app build.

### R2S-06 and R2F-24: the space button hit region (task 3.1)

- Red: `SpaceButtonHitRegionTests` in `tools/tests/test_mockup_design_audit_r2_system.py` failed on the unchanged file (`::after` content `""`, so a region of 6 pt above and below existed; the search field started at the button bottom, gap 0). Green after deleting the `.spacebtn::after` rule: the pseudo-element is `none`, the button is 44 pt, and the gap to the search field is 0 or more. The render audit `overlap` of the audit (74 by 6 pt) came from that region.
- Same defect as R2F-24 (the audit says so); one commit.
