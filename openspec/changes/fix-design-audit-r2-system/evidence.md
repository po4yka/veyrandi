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

### R2S-11, R2S-02, R2S-07, R2S-08: accessibility sizes and large text (tasks 2.1 to 2.4)

- Red: `AccessibilitySizeStateTests` (3 tests) failed on the unchanged file (no `ax3` or `ax5` key, no panel buttons, no scale tokens). `AccessibilityLayoutTests` failed before the fixes: the Add sheet tiles had 3 columns at xxL, AX3, and AX5 and `overflow-wrap: anywhere` (12 subtests), the heroes overflowed in 4 of 5 AX5 cases once the scale was applied (right edge 31 to 127 pt beyond the page), and the large titles used `anywhere` (4 subtests: Transactions, Планирование, Капитал, Analytics).
- Green: `python3 -m unittest discover -s tools/tests -p test_mockup_design_audit_r2_system.py` passes. Renders (audit harness, `.local-output/fix-r2-system/`): `ax5-overview.png` (large, EN) and `ax5-ru-compact-overview.png` (compact, RU) show the hero on one line at 0.86 and the title unbroken; the render audit reports `h-scroll` 528 against 440 on the Overview at AX5, which comes from the rows below the hero (see the hand-off below), not from the hero.
- Decision (R2S-11): the class is `a11y`, not `ax`, because `.ax` is the chart axis (`.ax span` set the digits of every hero to 12 pt until this was renamed). The type scale is a post-render pass because the artifact sets sizes per component; the tokens hold the table values.
- Decision (R2S-08): the audit asked the owner; the brief decided it (between words, never inside a word). One word wider than the line shrinks to fit, down to 0.7, and does not use an ellipsis: `test_root_mockup_adaptive` and `test_root_mockup_audit_p3` allow an ellipsis only on the inline toolbar title (critical text wraps), and the first version of this change used one.
- Found while rendering AX5 and not in R2S: other content still overflows sideways at AX5 (the summary sentence amounts, the Cash flow readout, the ring tile text, the period chevrons at 32 pt wide). A row amount was fixed because the Overview list showed it; the rest is listed as a hand-off.
- Not run: AX1, a compact AX3 pass of every screen, and sheets other than Add at AX5.

### R2S-10: a second cue for the selected tab (task 3.2)

- Red: `SelectedTabCueTests` failed on the unchanged file (no heavier symbol on the selected item). Green after the change; the label test checks the 600 against 500 label and a different symbol stroke in Graphite, light and dark.
- Decision: the first commit of this finding drew the outline variant for the unselected items. `test_mockup_tab_bar` records that native draws every tab symbol in its filled variant, so the follow-up commit keeps every symbol filled and uses the heavier symbol, the 600 label, and the lens as the cues that do not depend on color. `test_mockup_tab_bar.py` now accepts the class argument of `sf(s[2], ...)`.
- Render: `tab-graphite-light.png` and `tab-graphite-dark.png` (Planning selected in Graphite): the selected symbol is heavier, with the 600 label and the lens. Slate, Sage, and Stone keep the tint on the selected item (owner decision 1).
- Not run: the other palettes in a render (the cue is in the symbol and the weight, not in a color); VoiceOver reads `aria-current="page"`, unchanged.

### R2S-04, R2S-05: calendar hidden mode (tasks 4.1, 4.2)

- Red: `CalendarHiddenModeTests` failed on the unchanged file. R2S-04: the tile label read "Tuesday 1 September, 1 planned, €••••" (EN) and "вторник, 1 сентября, 1 плановый платёж, •••• €" (RU) in Planned and Recorded, and masked amounts in the day headers, the rows, and the Handled and Still to come figures had no name. R2S-05: the Recorded lead showed "Largest day €•••• · 1 Sep" in hidden mode.
- Green after the change (all subtests: EN and RU, Planned and Recorded). With amounts shown the Largest day fact is unchanged (asserted).
- Decision (R2S-05): the audit marks its own confidence medium because DESIGN.md does not name this fact. The fact names the day with the biggest total, a rank derived from amounts, and section 12 hides derived ranks, so it is dropped in hidden mode and the day count stays.
- Not run: VoiceOver, the calendar sheets in hidden mode (covered by the 2026-10-14 checks), a render of the hidden lead (the change removes one figure).

### Close (task 5.1)

- `python3 tools/run-python-tests.py`: 2730 tests in 171 workers, 10 failed workers. Real failures caused by this change were fixed (`test_root_mockup_adaptive` and `test_root_mockup_audit_p3`: the title ellipsis, replaced by shrink-to-fit; `test_mockup_tab_bar`: the tab symbols stay filled). The Chrome errors under load (about 10 tests across `test_mockup_design_audit_p1`, `_p2`, `_p2_calendar`, `test_mockup_device_chrome`, `test_mockup_tab_bar`) passed on a rerun by module: p1 22 tests, p2 and its two retried classes, device chrome 18 tests, calendar P2 and its retried class, tab bar 1 test, adaptive 4, audit P3 7, `test_mockup_design_audit_r2_system` 14.
- Still failing, by design: `test_design_md_colors.DesignColorTableTests` (`test_palette_table_matches_token_source` and `test_system_alpha_table_matches_token_source`). DESIGN.md section 9 lists the old IC tints and the old IC `--label2` alpha. This lane does not edit DESIGN.md; the exact rows are in the final report as a hand-off.
- `python3 tools/color_tokens.py --check --gate` exits 0; `token-matrix.py --gate --fail-only` ends `Gate: 0 failure(s)` for root-screens, upcoming-calendar, widgets, card-use-cases, difference-card, and the design index; `python3 tools/verify-skills.py` passes; `git diff --check` is clean; `./tools/openspec.sh validate fix-design-audit-r2-system --strict` is valid.
- Hand-offs (not edited here): DESIGN.md section 9 (IC tint rows, the IC `--label2` alpha, and the new `--seg-thumb` and `--seg-on` tokens), DESIGN.md section 11 (the AX3 and AX5 review states), `docs/design/AGENTS.md` (token list: `--seg-thumb`, `--seg-on`), `.agents/skills/ios-html-mockup/references/visual-system.md` (the IC tint and `--label2` rows; the lock then needs a refresh), and the AX overflow findings listed above.
