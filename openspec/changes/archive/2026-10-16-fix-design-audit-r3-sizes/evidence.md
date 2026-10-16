# Evidence

Production TDD is not applicable to this offline mockup. Layout defects are checked in renders of the pinned harness (`.local-output/fix-r3a/`, ignored by git) at AX3 and AX5, large and compact, EN and RU, with L and xxL as regression states.

## Sheets and pages (R3A-01, R3A-03, R3A-04, R3A-05, R3A-06, R3A-19)

- Red on the base file, green after: `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_audit_r3a_sizes.py'` (headless Chrome). Sheet and page tests: `SheetTests.test_the_navigation_bar_has_two_rows`, `test_the_import_stepper_shows_the_current_step`, `test_the_change_preview_and_settings_do_not_scroll_sideways`, `test_forms_dock_one_primary_action_on_one_line`, `test_the_cover_form_docks_its_action_and_keeps_a_disabled_state`, and `AskAiPageTests.test_the_route_action_clears_the_tab_bar_at_the_end_of_the_page`. On the base file all of them fail (117 failures in the whole module); on the fixed file 17 tests pass.
- Renders at AX5, large, EN and RU, `motion=reduced`, with the render audit: `t12-<sheet>-<lang>` for customize, settings, appearance page, data page, record, record edit, cover form, plan form, subscription form, Ask AI, AI change preview, and import. No sideways scroll, no word break, no overlap. The audit reports `page-overflow` and `clipped` on the record edit sheet (the hidden date input and the amount input, both judged false positives in the audit), and `truncated` on the collapsed toolbar title.
- R3A-03 decision: Cancel (or the close button) and Done keep their size, like the root toolbar, because a native navigation bar uses the Large Content Viewer; the title scales and wraps on its own row. This answers R3A-16 for sheets.
- R3A-19 decision: the Cover form takes the dock of the other forms, one rule for all forms. At an accessibility size the label does not wrap and shrinks to the button width (the Body size is the floor).

## Rows and sentences (R3A-02, R3A-09, R3A-12, R3A-13, R3A-14, R3A-15, R3A-17, R3A-21)

- Tests (red on the base file, green after): `WordsAndFiguresTests.test_no_word_breaks_inside_a_word_on_root_screens` (40 states), `test_a_sign_never_splits_from_its_amount` (20 states), `RowTests.test_chevron_sits_at_the_trailing_edge_of_its_row`, `test_the_cover_action_stacks_under_the_row_text`, `SentenceTests.test_a_sentence_has_one_size_and_its_chip_scales`, `test_the_separator_margin_follows_the_scaled_caption`, and `ChartTests.test_trip_cover_art_is_hidden_at_accessibility_sizes`.
- Renders with the render audit and a wide-element probe, large and compact, EN and RU, AX3 and AX5, five root screens (`s2-ax5-*`, `s3-ax3-*`): no word break, no sideways scroll, no element past the frame. The remaining audit reports are the known false positives (collapsed toolbar title, Housing chip colon tuck).
- Cause of R3A-09 and R3A-17: `fitFigures()` measured a `display: contents` chip name (no box, left 0) and shrank it to the Body size, and it measured the whole range of a sentence, so one wide figure shrank the words. It now skips boxless wrappers, measures the own text, and equalizes the sentence to the smallest figure size. A chip that is wider than its sentence shrinks as one unit (down to 0.7).
- R3A-13 decision: the sign and the currency sign are joined with U+2060 in text nodes at an accessibility size only, so the tests of the normal sizes keep the plain strings.
- R3A-15 decision: the entity mark scales by 1.35 (AX3) and 1.6 (AX5), an inline symbol by 1.45 and 1.9. This is about 0.7 of the cap height of the text; the column widths follow, so no row text wraps earlier than needed.
- R3A-21 decision: the cover art and the sticker are hidden at an accessibility size (the audit's fix).

## Charts and controls (R3A-07, R3A-08, R3A-10, R3A-11, R3A-16, R3A-18, R3A-20)

- Tests (red on the base file, green after): `ChartTests.test_chart_callouts_scale_and_ticks_drop` (pace, Capital history, Cash flow Over time; at least 19 pt at AX3 and 25 pt at AX5; only `delta` and `over` labels stay), `test_the_share_strip_has_no_label_inside_the_bar_and_the_ring_text_fits` (12 states), `ControlTests.test_the_week_strip_uses_initials_and_44_pt_day_buttons` (L, AX3, AX5, large and compact, EN and RU; the 44 pt width also holds at L compact), `test_a_segmented_control_is_a_vertical_list_at_accessibility_sizes`, and `RowTests.test_a_row_chevron_never_falls_below_its_row` (L, xxL, AX3, AX5).
- Renders `t4-ax5-lg-en-capital`, `t5-ax5-cp-en-planning`, `s2-ax5-large-en-overview`, `t11-ax5-cp-ru-analytics`: callouts at 26 pt, no axis ticks, vertical period control.
- R3A-08 decision: DESIGN.md has no chart text size at an accessibility size. The audit's target is used: a value-bearing callout is about half of the Body size (26 pt at AX5, 20 pt at AX3), and axis ticks, date labels, and the average capsule are dropped; the readout, the sentence, and "Show days as a list" carry the values. This is a DESIGN.md hand-off.
- R3A-16 decision: the root toolbar and the sheet bar items keep their size (a native bar uses the Large Content Viewer). The mockup already exempted the root toolbar; the sheet bar now follows. This is a DESIGN.md hand-off.
- R3A-20 decision: a vertical list, not a menu, because the options keep their buttons, state, and actions unchanged.
- Check at L (regression): `t13-L-cp-planning` against the base render `t13-base-L-cp`: same layout, plus the Cover rows lose the chevron that fell to the bottom left in both.
- Full suite once at the end: `python3 tools/run-python-tests.py` runs 2834 tests, 0 failed workers, 0 import errors, before the last chevron test was added; the new module alone passes (18 tests).
- No color changed; the color gates have nothing new to check.
