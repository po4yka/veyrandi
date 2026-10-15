# Evidence

Production TDD is not applicable to this offline mockup. Layout defects are checked in renders of the pinned harness (`.local-output/fix-r3a/`, ignored by git) at AX3 and AX5, large and compact, EN and RU, with L and xxL as regression states.

## Sheets and pages (R3A-01, R3A-03, R3A-04, R3A-05, R3A-06, R3A-19)

- Red on the base file, green after: `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_audit_r3a_sizes.py'` (headless Chrome). Sheet and page tests: `SheetTests.test_the_navigation_bar_has_two_rows`, `test_the_import_stepper_shows_the_current_step`, `test_the_change_preview_and_settings_do_not_scroll_sideways`, `test_forms_dock_one_primary_action_on_one_line`, `test_the_cover_form_docks_its_action_and_keeps_a_disabled_state`, and `AskAiPageTests.test_the_route_action_clears_the_tab_bar_at_the_end_of_the_page`. On the base file all of them fail (117 failures in the whole module); on the fixed file 17 tests pass.
- Renders at AX5, large, EN and RU, `motion=reduced`, with the render audit: `t12-<sheet>-<lang>` for customize, settings, appearance page, data page, record, record edit, cover form, plan form, subscription form, Ask AI, AI change preview, and import. No sideways scroll, no word break, no overlap. The audit reports `page-overflow` and `clipped` on the record edit sheet (the hidden date input and the amount input, both judged false positives in the audit), and `truncated` on the collapsed toolbar title.
- R3A-03 decision: Cancel (or the close button) and Done keep their size, like the root toolbar, because a native navigation bar uses the Large Content Viewer; the title scales and wraps on its own row. This answers R3A-16 for sheets.
- R3A-19 decision: the Cover form takes the dock of the other forms, one rule for all forms. At an accessibility size the label does not wrap and shrinks to the button width (the Body size is the floor).
