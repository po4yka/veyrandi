# Evidence

Production TDD is not applicable to these offline artifacts. Node VM tests exercise generated content and events through `tools/tests/mockup_runtime.cjs`. Layout is checked with the render harness; render file names are listed per finding. VoiceOver and native widget behavior are unrun.

Render files are in `.local-output/fix-widgets-calendar/` (ignored by git).

## WC-02, WC-06 Budget fixture and gauge

- Red: `python3 -m unittest tools.tests.test_widgets_audit_oct14`: 4 expected failures (envelopes 128.90 and 0.00, budget 372.00, ring fill 93 percent).
- Green: the same module, 4 passed. Independent Decimal check in the test: 243.10 + 168.40 + 96.22 = 507.72; Remaining -107.72; the last cumulative point is 507.72 on day 24; each envelope equals the Cash flow category value.
- Existing expectations of the old fixture ("€28", "Ahead of pace") in `test_widget_mockup_privacy.py` and `test_mockup_design_audit_p2_widgets.py` now check the over state ("€108", "Over budget", "over by €107.72"); no assertion was weakened. `test_widget_mockup_*.py`: 9 passed. `test_mockup_design_audit_p2_widgets.py`: 14 passed.
- Render: `wc02-after.png` (Budget small, medium, large in the over state). Native Lock Screen rendering and VoiceOver are unrun.

## WC-01, WC-28 Rectangular Lock Screen widgets

- Red: `python3 -m unittest tools.tests.test_widgets_audit_oct14`: 2 expected failures (a fourth line when stale, no amount cell, the days replaced by the time).
- Green: the module, 6 passed; `test_widget*.py`: 15 passed.
- Render: `wc01-after.png` (stale, amounts allowed): the Upcoming rectangle shows the date, "Weekly groceries" with a fixed "€45", and one status line with the time; the Budget rectangle keeps "€108 over · 6 days". An over gauge shows no stray dot.

## WC-07, WC-29 Hidden mode captions and Budget charts

- Red: `test_widgets_audit_oct14`: 2 expected failures (hidden Budget medium and large drew a chart; captions printed "Amounts hidden").
- Green: the module, 8 passed; `test_widget*.py` passed.
- Render: `wc07-after.png` (hidden Budget small, large: no stray line, the days left, the rows at the bottom edge).

## WC-08 Generic StandBy Cash flow

- Red: `test_widgets_audit_oct14`: 1 expected failure (the bare date and "Data date").
- Green: the module, 9 passed; `test_widget*.py`: 18 passed (the generic StandBy privacy test still passes).
- Render: `wc08-after.png`.

## WC-10, WC-11, WC-13 to WC-20 widget drift

- Red: `test_widgets_audit_oct14`: WC-10, WC-14, WC-18, WC-19 failed on the old header slot, header inside the first column, "in progress" captions, and the plane glyph. Green: 18 passed.
- WC-11 and WC-13: tests added after the edit; they pass, and were not observed red (stated in the handoff). Renders: `wc11-after.png` (Trip medium without the empty bar; Upcoming large list at the bottom edge).
- Red: WC-15 (no-break spaces, separator span, `fitCaptions`) failed first. WC-16 is layout only: `wc16-before.png` shows «Кафе и рестор…» at xxL; `wc16-after2.png` shows the status wrapped and the full name. Green: 18 passed; `test_widget*.py` 27 passed.
- Red: WC-17 failed on Поток денег, Капитал, and Платежи. Green: one name per block on every size and on the Lock Screen; the names equal the root screen names (`root-screens.html` lines 4363, 4373, 4402). Render: `wc17-lock2.png`.
- Red: WC-20 failed on the repeated title in the body, the vault glyph, and the stack caption. Green: passed. Render: `wc20-after.png`.

## WC-27 Accounts large widget and AX sizes

- Red: `test_widgets_audit_oct14` failed (no Accounts large widget). Green: 19 passed. Render: `wc27-after.png` (xxL: four rows, exact total, space at the trailing edge).
- WC-27 AX sizes declined: DESIGN.md section 16 has one larger-text rule for all sizes and no accessibility-size widget layout; the mockup draws the xxL step. A separate AX board would be a proposal, not a defect fix.

## Owner decisions 4 and 7 in widgets.html

- Red: `test_widgets_audit_oct14`: 2 expected failures (no "≈" on the converted figures, no "about" in the labels).
- Green: 21 passed; `test_widget*.py`: 30 passed. Existing expectations moved to the new text ("Lari account about €822.50", "Over ≈ €108", "over by about €107.72").
- Render: `dec4-cash.png`, `dec4-lock.png`. Decisions 3 and 5 do not apply to the widgets (no percent, no summary sentence). Em dash check: `grep` finds an em dash only in Russian strings.

## WC-03 Charge stream marks

- Red: `python3 -m unittest tools.tests.test_calendar_audit_oct14`: 1 expected failure (a circle and a path inside the stretched svg).
- Green: 1 passed. Render: `wc03-after.png` (round dots, the Netflix triangle at 22 Nov).

## WC-04 Twelve-month comparison

- Red: `test_upcoming_comparison_f08.py` (4 failures) and `test_upcoming_mockup_tracking.py::test_the_cost_views` failed after their expectations moved to two figures with ranges (the old expectation was two lines with 11 and 8 segments).
- Green: f08 4 passed, tracking 7 passed. Render: `wc04-after.png`.

## WC-05 Planned view order

- WC-05: the card test was rewritten first and failed (the card still held the strip, the rows, and the plan); the code then moved them to the Cost views sheet. Green: `test_upcoming_*.py` 28 passed; the two P2 calendar checks that read the old location (`test_russian_dates_plurals_and_money`, `test_small_controls_have_a_44_pt_hit_area_and_native_visible_metrics`) were pointed at the sheet and pass when run alone. Renders: `wc05-after.png`, `wc05-sheet.png`.
- WC-12 is recorded in its own commit.

## WC-12 Day counts and the Today pill

- Red: `test_calendar_audit_oct14` failed on the 10 pt count. Green: 2 passed with the 11 pt count (13 pt at xxL) as a badge on the disc and the compact pill.
- Renders: `wc12-after.png` (Recorded, xxL, light) and `wc12-dark.png`. The harness measures no layout; the renders show no count touching a number or the Today pill.

## WC-30 Recorded list position

- Red: `test_calendar_audit_oct14.py::test_wc30_recorded_list_opens_at_the_selected_day` failed (no scroll to the selected day). Green: 3 passed.
- The other calendar template modules stub `scrollTo` now: `test_upcoming_*.py` 28 passed; `test_mockup_design_audit_p2_calendar.py` 15 passed (539 s under load).

## Owner decision 3, WC-23, WC-24

- Red: four tests of `test_calendar_audit_oct14.py` failed on the whole percents, 32 pt labels, 10 pt ticks, and eight type levels. Green: 7 passed.
- Independent expectation: `largest_remainder()` in the test computes the shares with `Decimal`; the September rows, the legend (30.47, 28.21, 13.60, 11.32, 16.40, sum 100.00), the radial readout, the share of the month (6.40), and the price rise (7.70) match it. `test_upcoming_*.py`: 28 passed after their expectations moved.
- WC-23 "Largest in November" declined: November is the unique maximum (checked in the test). Renders: `wc24-after.png`, `wc23-after.png`.

## WC-09, WC-21, WC-22, WC-25 Add subscription, record entry, review

- Red: the four tests of `test_calendar_audit_oct14.py` failed first (tracked tiles and candidates, the amount row, the title, the repeated match). Green: 11 passed in the module.
- The other modules moved with the new flows and pass: `test_upcoming_*.py` 28 passed; `test_mockup_design_audit_p2_calendar.py` Language tests 4 passed (the whole module is run at the end).
- Renders: `wc09-after.png` (Added tiles and new candidates), `wc21-after.png` (amount-first record sheet), `wc22-after.png` (Repeats title).

## WC-26 Calendar hidden mode

- DESIGN.md section 12 defines hidden mode for every surface that shows amounts, so the state was added (not declined).
- Red: `test_wc26_hidden_mode_masks_every_amount_and_share` failed first (no hidden mode). Green: 12 passed in the module. The scan regex was run against the shown state and finds amounts there (the cost sheet shows "€1,194.86" and a spoken "€1,249.85"), and finds none in hidden mode.
- Renders: `wc26-planned.png`, `wc26-costs.png`.

## Owner decisions 4 and 7 in upcoming-calendar.html

- Red: `test_decision4_yearly_projection_carries_the_approx_sign` failed on the word "about". Green: 13 passed in the module; `test_upcoming_*.py` 28 passed after the one expectation ("≈ €38.81 a month") moved.
- Copy check: the render audit JSON of `wc03`, `wc04`, `wc05`, `wc09`, `wc12`, `wc21`, `wc23`, `wc24`, `wc26` has no `em-dash`, `exclamation`, or `emoji` finding. The name field is 44 pt (`wc21-after.png`: the only small target left is the shared currency control, noted in the handoff).

## Whole-suite run and follow-ups

- `python3 tools/run-python-tests.py` (2454 tests, 154 workers): 8 workers failed. Real failures that this change caused, fixed in the same change: the widget scope and title tests (the header spans the widget; one Russian name per block), the Lock Screen label test and the Russian widget test (a no-break space in "6 days", the "≈" and "около" marks), the calendar candidate tests (the review lists no matched row), and three root tests that render the calendar record sheet (the amount-fit pass needs CSSOM values; the Recorded scroll uses `scrollTop`).
- Load timeouts (Chrome `TimeoutExpired` under the parallel run), rerun alone and passed: `test_overview_sentence_sticker_glyph_follows_the_mark_ink`, `test_over_limit_readout_has_a_negative_symbol_and_label_color_text`, `test_ink_card_and_ink_lead_take_the_dark_values_and_page_cards_keep_the_light_values`, and `test_the_flat_chip_style_does_not_change_which_boards_are_not_accepted`.

## Render audit with the updated script (motion=reduced)

- After the coordinator note, the changed states were rendered again with `motion=reduced` and the updated `render-audit.js` (new `bad-value` and `word-break` checks; no report of content under floating chrome, visually hidden text, or `inset: 0` hit regions). Calendar: the add picker, repeats, found review, record sheet, cost sheet (English, hidden, Russian dark xxL), review, the Planned page, and the Recorded page at xxL. Widgets: Cash flow, Budget (shown and hidden), Accounts at xxL, Upcoming and Trip in Russian, the Lock Screen in Russian (stale), and the notifications. Files: `au-*.png/json` and `auw-*.png/json`.
- Result: no `bad-value` and no `word-break` finding in any state. One real defect was found and fixed: with every subscription matched, the "Checked against records" footnote sat on its header (`au-review` first run: two `text-overlap` findings); the footnote is a plain note when no row precedes it, and the rerun is clean.
- Remaining reports judged not defects of this change: the Add picker search field and the shared currency control of the amount block (small targets, present before; the currency control is named in the calendar handoff), three 8 pt hit-region overlaps of the found-review links, the long Russian "Предстоящие платежи" on the Lock Screen rectangle (an expected ellipsis, named in the widget handoff), a 471 pt board in a 520 pt window, and the hero digit and unit pair reported as an overlap.

## Final checks

- After the follow-ups: `test_widget*.py`, `test_widgets_audit_oct14.py` (21), `test_calendar_audit_oct14.py` (13), `test_upcoming_*.py` (28), `test_mockup_subscription_candidates_f04.py` (6), `test_mockup_audit_oct13.py` widget tests, `test_root_mockup_audit_p3.py` (7), and `test_root_mockup_taste_overview.py` (18) pass. `test_mockup_design_audit_p2_widgets.py` passed (14 tests, 246 s). `test_mockup_design_audit_p2_calendar.py` passed 14 of 15 in the whole-module run; `test_month_grid_follows_the_root_tile_rule` failed once on a Chrome start error (GCM login, no output) and passed alone (26 s).
- `python3 tools/color_tokens.py --check --gate` exit 0; `token-matrix.py --gate --fail-only` for both pages: 0 failures; `./tools/openspec.sh validate fix-design-audit-widgets-calendar --strict` valid; `git diff --check` clean.
