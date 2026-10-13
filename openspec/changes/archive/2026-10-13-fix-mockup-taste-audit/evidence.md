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

## Task 3: Planning, Capital, and Analytics

Scope: MA-4, MA-5, MA-6, MA-7, MA-9, MA-13, MA-15, MA-17, and OQ-2 in
`root-screens.html`; MA-15 in the chart gallery of `docs/design/index.html`;
MA-17 in `upcoming-calendar.html`. Each fix was checked against DESIGN.md
sections 4, 5, and 9 and the visual system first. No finding contradicts
DESIGN.md, so no item is "not changed". MA-15: DESIGN.md section 5 names no area
for the app pace chart; the soft fill under a line is the widget idiom of
section 16. MA-17: the visual system names the large sheet (from y = 62, opaque
grouped background); both artifacts now use it. The handoff section "2026-10-12
taste audit, Planning, Capital, and Analytics" records each change.

Red: `python3 -m unittest tools/tests/test_root_mockup_taste_planning.py` ran 9
tests: 9 failed for the expected reasons (the Status figure, the flat €754.44,
three "as of" and the group totals, the share insight, repeated occurrence
amounts and the trip card, the Active word, the area fills, the floating month
sheet, and missing exact percents).

Green: the same command ran 9 tests, OK. Tests:
`test_the_over_budget_lead_shows_the_overshoot_once_and_names_the_envelope_figure`,
`test_one_yearly_subscription_cost_with_the_known_price_change_everywhere`,
`test_capital_shows_each_total_and_the_as_of_date_once`,
`test_analytics_insights_repeat_no_share_of_the_categories_list`,
`test_planning_shows_each_item_and_amount_in_one_owner_block`,
`test_a_repeating_rule_shows_a_state_word_only_when_it_is_not_active`,
`test_the_pace_chart_has_no_area_fill`,
`test_the_month_grid_uses_the_large_sheet_shell_of_the_calendar`,
`test_secondary_percents_are_whole_with_exact_accessible_values`. The test
computes the subscription sums (787.44, 188.88), the shares, and the exact
percents independently with `Decimal` from the synthetic fixture values.

Existing tests updated because the fix changes the asserted behavior on purpose:

- `test_root_mockup_signature.py`: the over-state caption test now expects Even
  pace only and reads the chart readout (MA-4); the cover card shows on Overview
  only and Plans owns the trip on Planning (MA-9); the Insights rows, the "new"
  counts, the balance-sheet group headers, and the Subscriptions header, fills,
  and row text (MA-5, MA-6, MA-7, MA-9).
- `test_root_mockup_p1.py`: the rule rows have no hidden-amount footnote and no
  Active word; the block order check ends at Subscription review; the
  subscription blocks show the 12-month plan (€96.00, €1,267.44 / year).
- `test_root_mockup_sub_setup.py`: the cost entry shows no amount; the two
  readouts include the hidden exact share.
- `test_root_mockup_sub_track.py`: the row description and the decision
  sentence keep the exact +23.09%; the line shows 23%.
- `test_root_mockup_tiles.py`: the Russian templates take the percent text.

Other checks: `python3 tools/run-python-tests.py` ran 1781 tests in 112 workers
with 0 failed workers and 0 import errors. `token-matrix.py --fail-only` gave the
same 15 advisory warnings as before. `git diff --check` clean.

Browser: headless Chrome at a 440 pt frame, light, L, EN showed the Planning lead
with one overshoot, the Envelopes header, the Repeating payments rows without
amounts or Active, the Capital groups with names only, and the month grid as an
attached large sheet.

Review follow-up (2026-10-12): `test_the_cost_page_readouts_keep_the_visible_qualifier`
failed first ("38%" only) and `test_review_follow_up_removes_dead_code_and_keeps_one_sheet_fill`
failed first (`subsYear` in the source); the envelope wording check failed first on
"over envelope limits". All pass after the fix: the readout uses `scShareRead`,
the header reads "above envelope limits", and `D.subsYear`, the planning-lane
`plSubRow`, its two messages, and the `.bs-total` CSS are removed. The test helpers
round half up (`half_up`), as `Math.round` does; the month average keeps the
half-to-even of `subDiv`. Integration with main c8a664ac: the signature test reads
the RU over word "Перерасход", the area test accepts the fill of main's SF symbol
path, and `test_mockup_design_audit_p2.test_liabilities_change_line_glues_the_date_and_the_dot`
reads the Status word as a literal (it used the removed `PL_OVER`). Updated: the p1
money checks drop `D.subsYear`; `test_root_mockup_sub_setup.py` reads the visible
qualifier in the two readouts.

Limits: dark appearance, xxL, Russian layout, and VoiceOver reading of the hidden
exact values did not run. The flat yearly figure stays as fixture data
(`D.subsYear`) because no view shows it. The overridden planning-lane
`plSubRow` keeps its earlier text; the subscription lane replaces it at run time.

## Task 4: records, rates, Russian copy, and fixtures

Scope: BL-1, MA-16, MI-2, MI-4, and MI-5 in `root-screens.html`. The handoff
section "2026-10-12 taste audit, records and fixtures" records each change.
Decisions against DESIGN.md: rows follow section 4 Rows (the converted amount is
secondary) and the Accounts row pattern; list totals follow section 6 (≈); the
Overview Cash flow card and the Planning budget card follow the estimate state of
section 4 (the word Estimate and "an estimated"), so their heroes carry no ≈.
MI-4 round amounts: not changed, because the reconciled totals depend on them.

Red: `python3 -m unittest tools/tests/test_root_mockup_taste_records.py` ran 7
tests: 7 failed for the expected reasons (the EUR-first row, the converted hero
and 2.857 rate, totals without ≈, no Estimate state, Примерно and the two
translations, the old payees and the €750 template, the missing scenario).

Green: the same command ran 9 tests, OK. Two tests came after the first green run.
`test_the_planning_budget_card_is_in_the_estimate_state_too` was observed red with
its code reverted (`plEstimate` returning false: "Remaining · Expense limit" has no
Estimate), then green with the code restored. `test_the_ask_ai_correction_line_follows_the_same_rule`
failed first ("Your records say €1,378.22." without ≈), then passed after the claim
kept an `approx` flag and `aieClaim` added ≈ to the corrected value (not in hidden
mode; EN and RU). Tests:
`test_a_converted_row_shows_the_original_amount_first_and_the_converted_amount_with_the_sign`,
`test_the_record_detail_agrees_with_the_row_and_uses_the_fixture_rate`,
`test_totals_that_include_a_converted_record_show_the_approximate_sign`,
`test_the_overview_cash_flow_card_is_in_the_estimate_state_of_design_section_4`,
`test_the_planning_budget_card_is_in_the_estimate_state_too`,
`test_the_ask_ai_correction_line_follows_the_same_rule`,
`test_the_other_totals_of_the_converted_record_show_the_sign_too`,
`test_hidden_mode_masks_the_converted_record_detail`,
`test_russian_copy_uses_one_word_one_date_form_and_one_translation`,
`test_the_fixture_names_payees_without_category_words_and_the_rent_template_matches_the_plan`,
`test_the_cost_page_footer_is_true_by_default_and_the_lifecycle_scenario_shows_the_views`.
The totals test sums the fixture ledger with `Decimal` (expense 1378.22, income
3410.00, Groceries 243.10) and checks 150.71 × 0.35 = 52.75.

Existing tests updated because the fix changes the asserted behavior on purpose:

- Payee renames (MI-4): 35 tests in `test_root_mockup_records.py`,
  `test_root_mockup_more_menu.py`, `test_root_mockup_data.py`,
  `test_root_mockup_settings.py`, `test_root_mockup_signature.py`, and
  `test_root_mockup_actions.py` use the new names in their actions and
  assertions; typed inputs use "vela"; the parser test checks the duplicate with
  "vela 38.20" and the Groceries word with "supermarket 38.21"; the RU checks of
  `test_root_mockup_records.py` and `test_root_mockup_p1.py` allow the new typed
  names; the TSV sample row reads Little Nook; three negative checks now name the
  new payees so they stay meaningful.
- ≈ (BL-1): the Week and Top spending tile figures (`test_root_mockup_tiles.py`),
  the Ask AI totals and the corrected value (`test_root_mockup_p1.py`), the Planning caption with Estimate
  (`test_root_mockup_signature.py`), and two roll tests that now measure a second
  period step, because the first step leaves the week with the converted record
  and crossfades as a state change.
- `test_root_mockup_scenarios.py`: nine review scenarios, with Subscription
  lifecycle in the reset loop (MI-5).

Other checks: `python3 tools/run-python-tests.py` ran 1789 tests in 112 workers
with 0 failed workers and 0 import errors. `git diff --check` clean.

Review follow-up (2026-10-12): `test_the_other_totals_of_the_converted_record_show_the_sign_too`
failed first (the Net worth tile figure "+€2,075.78" had no ≈; then the Week change
line), and `test_hidden_mode_masks_the_converted_record_detail` failed first (the
hidden hero read "−€52.75"). Both pass after the fix. The Capital card sentence is
an estimate-state exception (DESIGN.md section 4). Updated: the Net worth and Week
assertions of `test_root_mockup_tiles.py` and the Difference check of
`test_root_mockup_taste_overview.py` expect ≈. Main's iPad tile geometry test
(`test_mockup_readiness_layout.py`) then failed: the ≈ at the hero size made the Net
worth figure 3 pt too wide at 186.5 pt; the tile sign now uses the currency size, and
the test passes.

Limits: dark appearance, xxL, Russian layout, and VoiceOver did not run.

## Task 5: combined checks

The branch is rebased onto main 1f54d62e (design audit P1/P2, the calendar in EN
and RU, detail pages that push, the planned-payment form context, the Trips
report route, the calm entry form, the Ask AI page without review controls). The root handoff has one dated section for each
task group; the calendar handoff has the two calendar sections. Combined checks
on the final tree:

- `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_taste_*.py'`:
  40 tests, OK.
- `python3 tools/run-python-tests.py`: 1894 tests in 119 workers, 0 failed workers,
  0 import errors.
- `python3 tools/verify-skills.py`: 44 skills verified.
- `./tools/openspec.sh validate fix-mockup-taste-audit --strict`: valid.
- `git diff --check main`: clean.
- `./tools/check.sh`: exit 0 (the Python suite above, lint, and the Swift package
  tests; production line coverage 93.13% against the 93.08% floor).

Limitations: the template tests prove generated text, labels, classes, and
dispatched actions. Headless Chrome renders observed the changed states in light,
L, EN only. Dark appearance, xxL, the Russian layout, pointer gestures, and
VoiceOver did not run. No Swift code changed, so native TDD does not apply.
