# Evidence

Production TDD is not applicable: the change edits a review script of a skill. The script tests run the real `render-audit.js` against a stub layout (`python3 -m unittest tools.tests.test_mockup_review_scripts`). Real layout is checked with headless Chrome through the design audit harness, with a copy of the edited script injected. No native, VoiceOver, or Simulator check applies.

Harness note: the harness runs under virtual time, so a sheet that animates in stays at its first frame and shows `targets: 0`. The baseline of the audit had that blind spot. Render sheet states with `motion=reduced` or read the new `animating` count.

## 1.1 Hit region

- Red: `python3 -m unittest tools.tests.test_mockup_review_scripts.RenderAuditTests`: three expected failures (static control with an `inset: 0` pseudo box in a positioned tile, a bordered containing block, a translate transform).
- Green: `python3 -m unittest tools.tests.test_mockup_review_scripts`: 35 passed. The old test that expected a static control to ignore its pseudo box encoded the defect; it now checks a control without a pseudo box and a pseudo box with `pointer-events: none`.
- Mutants killed: translation fixed to 0 (`test_pseudo_box_follows_its_translate_transform`), containing block replaced by the element box (`test_pseudo_box_of_a_static_control_is_placed_against_the_positioned_ancestor`), border width ignored (`test_pseudo_box_starts_inside_the_border_of_its_containing_block`).
- Render: `root-screens.html#screen=overview&mode=light&lang=en&frame=1` with the edited script (`.local-output/fix-audit/base-overview-light-top.json`): the two `small-target` findings of the baseline (`.tile-h` "Week" and "Top spending", 166 x 32) are gone; the hit region is the whole positioned tile.

## 1.2 Visually hidden text

- Red: three new tests failed (`test_visually_hidden_text_is_not_clipped_text`, `test_visually_hidden_text_is_not_compared_or_measured_but_its_copy_is_read`, `test_text_inside_a_visually_hidden_box_is_hidden_too`). `test_a_tiny_box_that_does_not_clip_shows_its_text` guards the clipping requirement and was green at once. Green: `python3 -m unittest tools.tests.test_mockup_review_scripts`: 39 passed.
- Real geometry: `p.private-note.vh` measures 1 x 13 pt (padding keeps the height), with `clip: rect(0 0 0 0)`. The rule is therefore a clipping box with a side of at most 2 pt, or an empty clip rectangle, and its descendants.
- Mutants killed: clip rule removed, minimum side replaced by maximum side, overflow requirement removed, clipped skip removed, small-text and text-overlap loops using all texts, ancestor walk removed.
- Render: `root-screens.html#screen=analytics&mode=light&lang=en&frame=1` (`as-an-light-top.json`): the `p.private-note.vh` clipped finding is gone (10 overlaps stay for the floating chrome item). With `motion=reduced` and the Categories sheet open (`catrep2.json`): no findings.

## 1.3 Chrome that content scrolls under

- Red: `test_content_that_scrolls_under_floating_chrome_is_no_overlap` and `test_content_that_scrolls_under_a_sticky_header_is_no_overlap` failed; `test_targets_in_one_chrome_in_one_scroller_or_in_two_scrollers_still_overlap` guards the real overlaps and was green at once. Green: `python3 -m unittest tools.tests.test_mockup_review_scripts`: 42 passed.
- Design change found by render: the first rule asked for a positioned box outside the scroller. The setup flow has a static `.dock` (a flex sibling of the scroller `.body` inside the absolute `.st-over`), so the rule now asks for a box outside every scroll container, or a sticky or fixed box inside the same one.
- Mutants killed: chrome outside any scroller always or never suppressed, sticky only, fixed only, any box in the scroller, `overflow-y: scroll` ignored, one direction only, missing scroller guard.
- Render with the edited script (`.local-output/fix-audit/`), old overlap count to new: `base-overview-light-top` 5 to 0 (6 overlaps with the tab bar remained after item 1.1), `base-overview-light-mid` 5 to 0, `base-capital-light-mid` 4 to 0, `base-planning-light-mid` 13 to 0, `as-setup1` 2 (docked Continue bar) to 0, `base-transactions-dark-top` 6 to 1, `ot-tx-d-sel` 13 to 1. Also 0 findings: `as-an-dark-mid`, `as-v-aiidle`, `ot-split`.
- Real finding kept: `button.spacebtn "Space: Personal"` against `button.rs-main "Search records"`, 74.1 x 6 pt (`base-transactions-dark-top`, `ot-tx-d-sel`). Both are page content: the 44 pt hit region of the space button reaches 6 pt into the search field.

## 2.1 Open sheet or dialog

- Root cause of `targets: 0` found by render: the harness runs under virtual time, so the Web Animations of a sheet that slides in stay at their first frame (`currentTime` 0, `transform: translateY(690px)`). The sheet is below the frame, so none of its controls is drawn in the frame. With `motion=reduced` the same state reports its controls. The scrim handling of the current script already measures the controls inside a sheet.
- Red: `test_targets_behind_an_open_sheet_are_not_visible`, `test_an_open_dialog_element_also_covers_the_page`, `test_the_topmost_sheet_covers_the_sheet_below`, and `test_animations_that_still_run_are_counted` failed. `test_a_sheet_outside_the_frame_does_not_cover_the_page` guards the mid-motion case and was green at once. Green: `python3 -m unittest tools.tests.test_mockup_review_scripts`: 47 passed.
- Mutants killed: modal rule removed, last modal replaced by the first, scrim keep clause removed, `aria-modal` or `dialog[open]` selector removed, out-of-frame filter removed, `playState`, finite-iteration, and root target filters removed, `getAnimations` ignored.
- Render with the edited script: `as-catreport2` (Analytics, Categories sheet, no reduced motion): `targets: 0`, `animating: 5`. The same state with `motion=reduced` (`as-catreport2-reduced`): 10 targets. `ot-tx-filters` 10, `ot-ov-cust` 22, `ot-ipad-add` 10, `as-st-data2` 3 targets (all were 0 in the baseline). In these states the page behind the sheet is `inert`, so the covered-page rule does not change the counts there; the stub tests prove it.

## 2.2 SVG text

- Red: `test_svg_text_is_measured_in_rendered_points` failed (an SVG text of 12 user units drawn at a 0.875 screen scale is 10.5 pt, also at a review scale of 0.5). Green: `python3 -m unittest tools.tests.test_mockup_review_scripts`: 48 passed.
- Mutants killed: screen scale ignored, review scale not divided, no screen transform read, the old unscaled size used. A guard in the test keeps an HTML element at 12 px and an SVG text at scale 1 clean. The `ownerSVGElement` test was dropped because only SVG graphics elements have `getScreenCTM`.
- Render: at the 1:1 root layout (`base-overview-light-top`, `as-an-light-top`, `base-capital-light-top`, `base-planning-light-top`) the SVG labels are 12 px at scale 1.000 and nothing is reported. At the compact profile (`ot-ov-compact.json`, `ot-pl-compact.json`) the same labels are drawn at 10 pt and the audit now reports them: 11 `small-text` findings on Overview (`€0`, `€100`, `€150`, `1` to `28` at 10 pt, `avg` at 9.2 pt) and 4 on Planning (`1 Sep`, `Today`, `30 Sep` at 10.1 pt, `Over €107.72` at 10.9 pt). The baseline audit reported none of them. They are real findings for the mockup lanes, not false positives.

## 2.3 Word broken mid-word (AS-7)

- Red: `test_a_word_broken_across_lines_is_reported` and `test_a_number_broken_across_lines_is_reported_and_visually_hidden_text_is_not` failed. Green: `python3 -m unittest tools.tests.test_mockup_review_scripts`: 50 passed. The tests cover a broken word, a normally wrapped text (no finding), a single-line text (not examined), a broken number, and visually hidden text (skipped).
- Mutants killed: the two-line pre-check removed, visually hidden text included, per-word test always true, line threshold never or always met, the word range start ignored, the text node type test removed. Two mutants are equivalent and survive by design: the minimum word length (a one-letter word cannot break) and `Math.min` against `Math.max` of the two line heights (the stub gives equal heights).
- Real Chrome: a synthetic node injected into the Overview page (`wbsynth.json`: a 55 px wide `overflow-wrap: anywhere` block with "10 categories here, 3 410,00 total") reports `word-break` "categories"; a 200 px wide wrapped sentence on the same page reports nothing. The Range line boxes of a wrapped word are therefore two boxes on two lines in Chrome.
- AS-7 itself is caught: the Settings root (`screen=analytics&mode=light&lang=en&frame=1&motion=reduced` with `stShow('root')`, `as-st-root-top.json`) reports `word-break` on `span.v "10 categories"` (word "categories"), and the screenshot shows "10 categorie" and "s" on two lines. The Settings sheet at xxL, at the compact profile, and in RU (`as-v-set-en-light-xxL`, `as-setru-dark-xxL`, `wb-set-en-compact`, `wb-set-ru-compact`) does not break the word and reports nothing.

## 2.4 The text "undefined" or "NaN" (PC-01)

- Red: `test_the_literal_text_undefined_or_nan_is_reported` failed. Green: `python3 -m unittest tools.tests.test_mockup_review_scripts`: 51 passed. The test covers "undefined" and "NaN" as whole words, no match in "Banana and Nanny", "Undefined behavior", "XNaN and undefinedly", and a visually hidden "Balance NaN" that is still read.
- Mutants killed: `undefined` removed, `NaN` removed, the leading and trailing word boundary removed, the case flag added, the copy loop reading only the seen text.
- Render: Planning, Plan detail of the Tbilisi trip, Record payment (`ACTION_HANDLERS['pln-pay']('ps-2')`, `motion=reduced`, `pc-recpay.json`): `bad-value` "undefined" on `p.rec-ctx.rec-plan-ctx` ("Settles the planned payment: Tbilisi trip, due 0 undefined."). The baseline `pc-recpay.json` had 20 targets, one overlap, one clipped, and one page-overflow; now 20 targets, the page-overflow (kept) and the new `bad-value`. The overlap (content under the toolbar) and the clipped (a `.vh` node) are gone.

## 3.1 Real renders of the baseline states

Command shape: `render-mine.sh <worktree root-screens.html> '<fragment>' <name> '<js>' <W,H> '' <worktree>/.local-output/fix-audit` (the harness `render.sh` with the audit script of this worktree injected and all findings kept). Sheet states use `motion=reduced`, because the harness runs under virtual time and a sheet that slides in stays at its first frame. Old counts are the baseline JSON of `.local-output/design-audit/`; new counts are from this change.

| State | Old | New |
| --- | --- | --- |
| `base-overview-light-top` | small-target 2, overlap 5 | none |
| `base-overview-light-mid` | overlap 5 | none |
| `base-capital-light-mid` | overlap 4, clipped 3 | none |
| `base-capital-dark-top` | overlap 7, clipped 1 | none |
| `base-planning-light-mid` | overlap 13 | none |
| `base-transactions-light-top`, `base-transactions-dark-top`, `ot-tx-d-sel` | overlap 6, 6, 13 | overlap 1 each: `spacebtn` "Space: Personal" against `rs-main` "Search records", 74.1 x 6 pt (real) |
| `as-an-light-top` | overlap 10, clipped 1 | none |
| `as-setup1` (docked Continue bar) | overlap 2, clipped 1 | none |
| `ot-ov-xxl-tiles` | small-target 3, overlap 4 | none |
| `as-catreport2`, `ot-tx-filters`, `ot-ov-cust`, `as-st-data2`, `as-st-root-top` (sheets) | targets 0 | targets 10, 10, 22, 3, 13 with `motion=reduced`; without it `targets: 0` and `animating: 5` |
| `pc-recpay` (PC-01) | overlap 1, clipped 1, page-overflow 1 | page-overflow 1 (kept), `bad-value` "undefined" (new) |
| `as-st-root-top` (AS-7) | targets 0 | `word-break` "categories" (new) |
| `ot-ov-compact`, `ot-pl-compact` | no small-text | small-text 11 and 4 on SVG chart labels drawn at 9.2 to 10.9 pt (new, real) |
| `as-an-more` | small-target 5, overlap 2, clipped 1 | small-target 5 (menu items 250 x 42 pt, real), overlap 2 (the open menu over the toolbar buttons "Ask AI" and "More"; a popover is not covered by the modal rule), clipped 0 |

Real findings that stay: the 42 pt menu items, the 6 pt space button overlap, the page overflow of Record payment, and the menu over the toolbar.
