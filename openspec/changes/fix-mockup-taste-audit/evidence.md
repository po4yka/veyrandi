# Evidence

This change affects DESIGN.md, the ios-html-mockup visual system reference, and the HTML
review artifact. TDD uses the artifact's generated markup and action boundary through
`tools/tests/mockup_runtime.cjs`. No Swift behavior changes; native TDD is not applicable.
The Node harness does not measure layout, color, or focus.

Baseline before the change: `python3 tools/run-python-tests.py` ran 1755 tests in 110
workers with 0 failed workers. `./tools/openspec.sh validate fix-mockup-taste-audit
--strict` passed.

## Task 1: owner decisions

Documentation only; TDD is not applicable. DESIGN.md section 2 records the compact tile
figure style, section 4 the secondary percent rule, and section 9 the chrome mask rule;
the visual system reference records the tile figure row and the mask rule. Checks:
`python3 tools/verify-skills.py` (33 skills verified), `test_design_index*.py` and
`test_skill_integrity.py` passed, `git diff --check` clean.

## Task 2: Overview and shared rows

Scope: MA-1, MA-2, MA-3, MA-8, MA-10, MA-11, MA-12, MA-14, MA-18, PR-1, MI-3
in `root-screens.html`, and MA-3 and MA-18 in `upcoming-calendar.html` and
`difference-card.html`. The handoff section "2026-10-12 taste audit, Overview and
shared rows" records each change and the new review options. MI-1 is not
changed: owner decision 2026-10-04 in DESIGN.md §7 fixes the label form and the
qualifier.

Correction (team lead review against DESIGN.md): the first pass changed the MI-1
fact card and added a leading Record swipe. Both are reverted. DESIGN.md §5 gives
the swipe Postpone and Skip. Red: the updated module ran 17 tests, 4 failed
(`test_fact_card_keeps_the_label_and_qualifier_of_design_section_7`,
`test_record_payment_stays_in_the_row_menu_and_the_occurrence_sheet`,
`test_row_menu_follows_the_order_of_the_occurrence_sheet`,
`test_trailing_swipe_gives_postpone_and_skip`). Green: 17 tests, OK. The row menu
order is the occurrence sheet order: Approve, Record payment or Record early,
Link a record, Postpone, Skip this payment. The MI-1 lines of the artifact and
the MI-1 assertions of `test_root_mockup_audit_p3.py` and
`test_root_mockup_signature.py` are again the base text.

Red: `python3 -m unittest tools/tests/test_root_mockup_taste_overview.py` ran 15
tests: 15 failed for the expected reasons (die-cut marks by default, runway by
default, inline `.rec-pay`, no `occ-row` menu, symbol in the planned line, header
total, "Cash flow" in the tile foot, `.ndot`, no avatar badge, calendar glyph in
the tile foot, "Add a transaction", Geist in the tile figure rule, "About 0.5" and
the rule note on the card, the Repeat recent footer).

Green: the same command ran 15 tests, OK (first pass). Tests now (one or more for each finding):
`test_entity_marks_are_flat_in_every_chip_style` (after the rebase onto main: the
design audit P2 removed the die-cut branch and its proposal, so the MA-1 review
option was dropped),
`test_overview_upcoming_shows_the_compact_list_and_the_runway_only_under_its_review_option`,
`test_planned_rows_have_no_inline_record_button`,
`test_record_payment_stays_in_the_row_menu_and_the_occurrence_sheet`,
`test_row_menu_follows_the_order_of_the_occurrence_sheet`,
`test_trailing_swipe_gives_postpone_and_skip`,
`test_skip_from_the_row_menu_changes_the_occurrence_without_the_sheet`,
`test_one_planned_row_secondary_line_in_the_root_and_the_calendar`,
`test_overview_categories_header_repeats_no_total_of_the_sentence`,
`test_net_worth_tile_names_the_difference_like_the_hero`,
`test_new_mark_is_visible_text_not_a_dot`,
`test_sync_conflict_avatar_shows_a_symbol_badge`,
`test_tile_footers_have_no_decorative_calendar_glyph`,
`test_one_add_label_in_the_empty_period_and_the_other_artifacts`,
`test_compact_tile_figures_use_the_system_font`,
`test_fact_card_keeps_the_label_and_qualifier_of_design_section_7`,
`test_app_layer_has_no_reviewer_style_text_in_the_chooser_and_record_detail`.

Existing tests updated because the fix changes the asserted behavior on purpose:

- `test_root_mockup_audit_p3.py`: the empty-period sentence and the calendar row
  "Repayment · Handled".
- `test_root_mockup_p1.py`: seven payment steps now open the occurrence sheet
  before Record payment; three iPad checks find the record page by
  "Amount, account, and date".
- `test_root_mockup_records.py`: five payment steps open the occurrence sheet
  first; the plan-row control test now checks the row menu
  (`test_the_plan_row_pay_control_is_in_the_row_menu_not_an_inline_button`); the
  other-space test checks the menu anchor; the Repeat recent test expects no footer.
- `test_root_mockup_budget.py`: the locked group name.
- `test_root_mockup_settings.py`: the conflict badge instead of the dot.
- `test_root_mockup_tiles.py`: "Difference" in the Net worth tile foot.
- `test_root_mockup_signature.py`: runway tests set `S.runway = 'on'`; `.ndot`
  counts became `.nmark`.
- `test_upcoming_mockup_audit_p2.py`: the sheet name "Add a record".
- `test_mockup_design_audit_p2.py` (main R10b): the planned-payment form opens from
  the row menu, because the inline Record button is gone (MA-3).

Other checks: `python3 tools/run-python-tests.py` ran 1770 tests in 111 workers
with 0 failed workers and 0 import errors. `token-matrix.py --fail-only` gave the
same 15 advisory warnings as the base version (no new color pair). `git diff
--check` clean. `./tools/openspec.sh validate fix-mockup-taste-audit --strict`
passed.

Browser: headless Chrome at a 440 pt frame, light, L, EN showed the tile figures in
the system font, no calendar glyph in the tile footers, "Difference … · valuation …"
in the Net worth foot, the conflict badge on the avatar, the visible New mark and
the fact card with its qualifier, the open trailing swipe with Postpone and Skip,
and the row menu.

Review follow-up (2026-10-12): `test_review_follow_up_leaves_no_stale_code_or_handoff_rows`
failed first (the unused `.sr-t` CSS); it passes after the fix removed `.sr-t`, the
stale "leading swipe" comment of `upRow`, and the handoff row "Die-cut sticker
(proposal)", which now says that no entity mark uses the sticker (MA-1).

Limits: dark appearance, xxL, Russian layout, the menu position, pointer swipe
gestures, and VoiceOver did not run. A programmatic scroll followed by `render()`
closes an open swipe (the Transactions swipe does the same). No default fixture
row is due and fixed, so the Approve menu item is tested through the menu builder
of an added overdue plan.
