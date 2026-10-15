# Evidence

Production TDD is not applicable to this offline artifact. Node VM tests exercise templates and events. Layout is checked in headless Chrome renders (`.local-output/fix-ot/`, ignored). VoiceOver, native, and real-device checks are unrun.

Declined findings are listed here with the reason.

## OT-01 / AS-1 RU category Health

- Red: `python3 -m unittest tools.tests.test_root_mockup_audit_oct14_ot`: `tr('Health')` gave «Состояние работы» in RU.
- Fix: the Workflow profile page labels the run status with the new key "Run status" (RU «Состояние работы»); "Health" keeps «Здоровье».
- Green: the same module, 1 test passed.

## Estimates (owner decision 4; OT-05 mark, critic caption)

- Red: `python3 -m unittest tools.tests.test_root_mockup_audit_oct14_ot`: the Overview hero had no mark, the sentence said "spent an estimated", the readout figures had no mark, and the planned estimated row showed the word Estimated.
- Fix: the Overview hero, sentence, readout, Cash flow detail, Planning and Capital sentences, and planned estimated amounts use "≈" on the figure. The word Estimate stays once in the Overview caption. Its reason is in the Cash flow detail that the sentence opens (DESIGN.md of 2026-10-07 keeps the conversion basis out of an Info button on this card, so no Info button was added).
- Green: the same module, 2 tests. Existing tests that asserted the old wording changed with it (capital, cashflow, p1 occurrence, signature, taste_records); the assertions keep their strength.
- Root suite (all 44 modules that read root-screens.html, 1687 tests): all passed; one Chrome timeout under parallel load (`test_mockup_glass_review`) passed alone, 12 tests.
- Render: `.local-output/fix-ot/est-overview.png` (before: `base-overview.png`).

## Summary sentence colon (owner decision 5; OT-17, CC-10)

- Red: `test_summary_sentence_colon_is_flush_to_the_chip`: EN read "went to Housing €752.50" with no connector.
- Fix: the EN and RU templates take the punctuation span after the chip (`{colon}`), and the span pulls back by the sticker padding (-.42em), so the colon touches the label. RU had a raw colon inside the nowrap span, which left the gap.
- Green: `tools.tests.test_root_mockup_audit_oct14_ot` 3 tests; taste (40) and localization (13) modules pass. Render: `.local-output/fix-ot/colon-ru2.png`.

## Overview tiles follow the period control (owner decision 2)

- No code change: the mockup already conforms in every reachable state. Week and Top spending read one window (`ovWeekDays`), Net worth reads the month, an empty period empties both week tiles together, and a period without demo data (the prototype has September only) draws no tile, so no tile can claim "this week" for another month.
- Test only: `test_overview_tiles_follow_the_period_control` passed on the first run (green, no red phase, because the behavior already held). It now guards the rule.
- Hand-off: DESIGN.md block table needs the "Follows the period control" column (DM-02), which another lane owns.

## OT-04 Upcoming total and rows

- Red: `test_upcoming_total_names_the_payment_count_that_the_rows_do_not_show`: the header read "€828.89 · 14 days" above three rows of six payments.
- Fix: the Overview header reads "€828.89 · 6 payments · 14 days" (RU «6 платежей»). Green: the same module, 5 tests. The Planning Upcoming block lists every day, so it keeps its header.

## OT-05 Net worth tile text

- Red: `test_net_worth_tile_does_not_rename_the_lead_difference`: the tile line read "Difference ≈ +€2,031.78 · valuation +€44.00", the lead hero again.
- Fix: the line reads "Cash flow ≈ +€2,031.78 · valuation +€44.00" (RU «Движение денег»). The mark was added by the estimate commit, so each figure carries one mark. Three older tests (tiles, taste_overview, taste_records) asserted the old name MA-10 and changed with the finding.
- Green: the same module, 6 tests; tiles 30, taste 40.

## OT-06 Top spending tile figure

- Red: `test_top_spending_figure_names_its_category_not_the_week`: the line above the figure read "This week" over ≈ €90.95, which is only Groceries (the Week tile shows €137.97).
- Fix: the line reads "Groceries this week" (RU «Продукты на этой неделе») and the foot reads "66% of this week". The empty state keeps "This week". Older tiles tests changed with the text.
- Green: audit module 7 tests, tiles 30, taste 40, localization 13. Render: `.local-output/fix-ot/tiles-after.png`.

## OT-08 Estimate mark bound to its amount

- Red: `test_the_estimate_mark_is_bound_to_its_amount_with_a_no_break_space` on the previous commit: the sentence text held "≈ €1,378.22" with a breaking space (run against `HEAD:root-screens.html` through `MOCKUP_PATH`). In the audit render the RU xxL Transactions summary printed "≈" alone above the amount.
- Fix: every "≈ " prefix is "≈" plus U+00A0. The test reads Overview, Transactions, Planning, Capital, and Analytics in EN and RU and finds no "≈" followed by a breaking space.
- Green: audit module 8 tests. Tests that assert the old plain space now expect U+00A0 (capital, cashflow, p1, records, tiles, taste_overview, taste_records). Render: `.local-output/fix-ot/tx-xxl-ru.png` shows the mark on the amount line (the summary row still overflows by about 16 pt; it belongs to the Transactions summary task, 3.2 and 3.4).

## Critic: Overview daily average

- Red: `test_the_resting_daily_average_is_body_size_and_a_selected_day_keeps_the_large_readout`: no body-size rule; the resting figure was 30 pt (38 pt at xxL) under the chart, a second hero.
- Fix: the resting figure uses `.cash-big.rest` (17 pt, 21 pt at the larger size). A selected day keeps the large readout. `approxM` now puts the mark inside the figure span, so the inline-flex readout line cannot split "≈" from its amount (render showed a gap).
- Green: audit module 9 tests; root suite of 1694 tests ran with only Chrome timeouts under parallel load (7 Chrome-based tests, rerun at the end). Render: `.local-output/fix-ot/ov-readout.png`.

## Render audit: chart text on the compact profile (coordinator note)

- Red: `test_the_overview_chart_viewbox_is_the_content_width_so_labels_keep_their_size`: the Overview cash chart viewBox was a fixed 400 on the 335 pt compact content, so its 12 px labels drew at 10 pt and the avg pill at 9.2 pt (11 small-text findings in `.local-output/fix-ot/ov-compact.json`).
- Fix: `ipdChartW()` returns the content width of the profile (400 large, 335 compact; unchanged on iPad). The Planning and Capital charts share the helper and follow.
- Green: audit module 10 tests; adaptive, cashflow, capital, budget modules pass. Render audit on `ov-compact2`: 0 findings.

## OT-07 Filtered Transactions scope

- Red: `test_the_filtered_state_names_its_scope_once_in_tokens_and_has_one_result_line`: the scope appeared in the search field, the token, "Filtered records · Vela", "4 matching records · …", and "4 records · Sep 2026 · Category: Groceries · Search: Vela".
- Fix: Clear (`clear-search`) is the last item of the token row, "Filtered records" is gone, and the list caption `#rec-res-line` stays as a visually hidden live status. The visible result line is the summary line. RU «Сбросить».
- Green: audit module 11 tests; records (455), localization, actions, confirmed_defects modules pass. Render: `.local-output/fix-ot/tx-filtered.png`.

## Critic: Transactions hierarchy, OT-23 compact wrap

- Red: `test_transactions_summary_leads_with_difference_and_never_wraps_two_plus_one`: Income, Expense, and Difference were three equal 17 pt figures in a wrapping row (2 + 1 on the compact profile; overflow in RU xxL).
- Fix: Difference is first and leads at 28 pt on its own line; Income and Expense follow at 15 pt on one line. The row is 1 + 2 by design, so it cannot wrap 2 + 1.
- Green: audit module 12 tests; composition, taste, localization pass. Renders: `tx-compact.png` and `tx-xxl-ru2.png` (render audit 0 findings).

## OT-09 Day-total bar

- Red: `test_day_headers_carry_no_unlabeled_total_bar`: every day header drew a 3 pt bar scaled to the €702 rent day, with no label.
- Fix: the bar, its CSS, its builder, its motion hook, and its review note are removed. Two signature tests that covered the bar were removed with it, and the gradient test no longer lists it.
- Green: audit module 13 tests; data and design_index_decisions modules pass.
- Hand-off: `docs/design/index.html` still lists the proposal "Day-total bars" (DECISIONS) and `docs/design/mockups/README.md` may describe it; the index lane should mark it not accepted or remove it.

## Day totals with a converted record (owner decision 4)

- Red: `test_a_day_total_with_a_converted_record_carries_the_estimate_mark`: the 22 Sep header read "−€65.74" although it holds the lari record.
- Fix: the day total carries the mark when a record of that day is converted ("≈ −€65.74"); other days stay exact.
- Green: audit module 14 tests.

## Critic, copy: row origin words

- Red: `test_row_meta_uses_spoken_words_for_the_capture_origin`: rows ended in "· Text", "· Voice", "· Notification", "· Document".
- Fix: the row says "Typed", "Dictated", "From a bank alert", "From a document" (RU «Набрано», «Надиктовано», «Из банковского уведомления», «Из документа»). The record detail keeps the Source noun. Receipt photo, Import, and Split keep their words, because the critic named four. The older records test changed from "· Text" to "· Typed".
- Green: audit module 15 tests; localization and the records source test pass.

## OT-15 Hidden Transactions

- Red: `test_hidden_transactions_say_amounts_are_hidden_once_and_keep_dates_and_context`: the masked hero had no label and every row repeated "Amounts are hidden".
- Fix: the hero gets the caption "Difference · 1–24 Sep"; rows (and the Dated after today and Before September groups) show date · category · account; the note is said once in the lead. Select mode keeps its checkboxes.
- Green: audit module 16 tests; audit_p3, security, data, state, cashflow pass. Render: `.local-output/fix-ot/tx-hidden.png` (0 audit findings).

## OT-10 Daily records sheet and OT-24 Selected day (one commit: both live in the cash chart component)

- Red: `test_daily_records_sheet_is_a_ledger_not_a_stack_of_cards` (tinted four-line card buttons under a four-line explainer) and `test_a_selected_day_offers_one_operations_command_and_a_second_tap_clears` (a card with a heading and an explainer plus Show operations and Clear selection pills, on top of Show as list).
- Fix OT-10: the sheet is a ledger: one scope line, ledger rows (day, record count, expense, income; the row selects its day), then the average and the unavailable range. The explainer is gone.
- Fix OT-24: one action row: Show operations (when the day has records) and Show as list. The readout already names the day, so the card, its explainer, and the Clear pill are gone. A second tap on the selected column clears it (the press records the earlier selection, so the selecting tap never counts as the second one), and Escape clears it for the keyboard. Hand-off for native: a custom VoiceOver action "Clear selection" replaces the pill.
- Older tests changed with the behavior: cashflow (list, drag, tap, empty day, operations) and signature (scrub). The dead `cash-clear` action is removed.
- Green: audit module 21 tests; cashflow, audit_p2, signature pass. Renders: `sheet-daily-after.png`, `ov-selected-day.png` (0 audit findings).

## OT-21 / PC-24 / AS-24 Shared menu row

- Red: `test_the_shared_menu_row_is_one_44_pt_target`: `.menu button` had min-height 42px.
- Fix: one 44 pt row in the shared menu component (it serves the More, Space, record, and trip menus, so PC-24 and AS-24 follow without a change in those screens).
- Green: audit module 22 tests; more_menu and settings modules pass.

## OT-27 iPhone Add label

- Red: `test_the_iphone_add_control_keeps_its_label_at_compact_width_and_larger_text`: two rules hid the label at the compact profile and at the larger text size.
- Fix: the iPhone keeps the labeled Add at the compact width (padding and size tightened) and at xxL. The label hides only after the large title has scrolled away at the compact width, because the inline title needs the room (the render audit reports a transient `truncated` finding at 0.6 s while the avatar collapses; the steady state measured 84 of 84 px). The iPad xxL rule stays, as a selector that only matches the iPad profiles, for the iPad lane.
- Green: audit module 23 tests; adaptive, composition, audit_p2, tab_bar pass. Renders: `add-compact-ru.png`, `add-xxl-ru.png`, `add-compact-ru-scrolled.png`.
- Hand-off (iPad lane): `.device[data-profile^="ipad"] .app.xl .toolbar .tb.add span{display:none}` still hides the label on iPad at xxL (IP-09).

## Critic: "Show as list" label

- Red: `test_the_overview_chart_list_command_says_days`: the command read "Show as list".
- Fix: the Overview cash chart command reads "Show days as a list" (RU «Показать дни списком»). Other charts keep their own list commands. The same commit corrects the OT-27 test so that it allows the compact label rule that hides the label only after the large title scrolled away.
- Green: audit module 24 tests.

## OT-11, OT-12 Add chooser detent, short pickers, template inset

- Red: `test_the_add_chooser_is_a_medium_sheet_short_pickers_are_not_large_and_template_rows_align`: the chooser sheet filled the screen (882 pt, DESIGN.md section 6 says medium), the Type list and attachment sources were large sheets, and a template row lead sat at 9 pt against 16 pt in Repeat recent (the `.ic` wrapper of `recTplLead`).
- Fix: the chooser carries `data-detent="medium"` (iPhone max height 60%, the body scrolls; the form still selects the large detent in the same update); `rec:type` and `rec:attach-src` are sized to their content; a template row uses the same tile lead as a repeat-recent row.
- Green: audit module 26 tests; records (455), taste_records, p1 pass; the p1 test for chart widths now expects the content width (400 large, 335 compact), a consequence of the earlier chart viewBox commit. Renders: `add-before.png`, `add-after.png`.

## OT-13 Edit record sticker over the Save bar

- Red: `test_a_docked_save_bar_stacks_above_sticker_marks_in_the_form`: the sticker mark has z-index 1 and the docked bars (`.rec-dock`, `.st-dock`) had none, so a trip sticker scrolling under the bar painted over it.
- Fix: both docked bars take z-index 2. Layout-only; the stacking order is read from the style rules (no render of the trip form was taken).
- Green: audit module 27 tests.

## OT-14 Record detail

- Red: `test_record_detail_does_not_repeat_the_hero_or_show_empty_rows`: an €18-class purchase page repeated the hero in an Amount row and showed "Existing disputes 0" and "Return by None".
- Fix: the Amount row is gone (Currency, Account, Type, Date stay; a converted record keeps its Conversion group); "Existing disputes" shows only when a dispute exists; the Return by row is an "Add return date" action until a date exists (RU «Добавить дату возврата»), so the action stays reachable.
- Green: audit module 28 tests; purchase_decision, connection workflows, taste_records pass.

## OT-18 Transfer message

- Red: `test_transfer_form_names_a_missing_amount_once`: an empty Transfer form printed "Enter an amount above zero." under Sent and again in the docked Save reason.
- Fix: the Sent field says nothing before input, as the expense form already does ("the docked Save says why it is grey"). A typed zero still shows one reason.
- Green: audit module 29 tests; 60 transfer tests of the records module pass.

## OT-19 Planned payment form

- Red: `test_planned_payment_form_keeps_its_type_on_one_line_and_asks_for_the_amount_before_the_amount_type`: the Type value "Planned payment" wrapped to two lines (`.grp .cell .v` max-width 45%), and the Amount type control came before the amount.
- Fix: the form-type value does not wrap (`.rec-typecell .cell .v`), and the order is Type, Type of plan, Name, Amount, then Amount type. Two type controls remain before the amount: the form Type row is the sheet mode switch shared by all entry forms, and Type of plan is the plan kind.
- Green: audit module 30 tests; records (455), plan and budget workflows pass. Render: `.local-output/fix-ot/planned-after.png`.

## OT-20 Filters sheet

- Red: `test_rows_without_a_lead_have_flush_separators_and_the_token_remove_target_is_44_pt_wide`: the row separator always started at 54 pt (under a lead mark), so the Filters rows, which have none, drew separators 54 pt in; the token remove control was 32 plus 6 = 38 pt wide.
- Fix: `.row+.row:has(>.row-main>.tx:first-child)::before{left:0}` for any row without a lead mark (the Daily records ledger rows too); the remove control is 38 pt wide with a 6 pt reach, 44 pt in total.
- Green: audit module 31 tests. Render: `.local-output/fix-ot/filters-after.png`.

## OT-22 AI draft review and Select panel

- Red: `test_select_commands_pair_and_show_only_the_one_that_applies`: the draft review bar offered "Accept all" beside "Select none" (always both), and the Select panel commands were plain text.
- Fix: the review bar says "Select all" (action name unchanged) and shows only the command that applies (none selected: Select all; all selected: Select none; partial: both). The Select panel of the Transactions list uses tinted capsules like the other sheet actions. Review and select tests kept their action names.
- Green: audit module 32 tests; records (455), p1, taste_records, localization pass (the records select-mode test passed after the list keeps its three commands in the partial state). Render: `.local-output/fix-ot/select-after.png`.

## OT-26 Saved sheet title

- Red: `test_a_saved_record_without_a_payee_or_category_is_titled_by_its_category_state`: a saved expense with no payee and no category read "Record · −€5.00".
- Fix: the fallback title is the category state, "Uncategorized" (RU already translates it), in the Saved sheet and in the ledger row.
- Green: audit module 33 tests; 35 records tests on saved, title, and payee.

## OT-02 Customize Overview

- Red: `test_customize_overview_is_an_ordered_list_with_row_menus_and_bar_buttons`: each row was a card with three grey pills (Move up, Move down, Hide), and Done and Cancel were at the end of the scroll.
- Fix: an ordered list (`.grp` of `.dash-row` cells, 58 pt rows) with a drag handle, the name, and one row menu per row (Move up, Move down, Move to top, Move to bottom, Hide; only the moves that apply); a hidden block offers Show; Cancel and Done sit in the navigation bar (Cancel goes back when the sheet was pushed from Settings). The intro paragraph is unchanged: it holds prototype text that the Analytics and system lane owns (AS-5). The handle is the drag affordance only: this prototype moves rows through the menu (the move still settles the neighbors with the existing motion).
- Tests that clicked the old pills now open the row menu first (actions, signature, p1, settings); the Add label test (OT-27) and the filter token width (OT-20) were updated in the same run.
- Green: audit module 34 tests; actions, localization, audit_p3, tiles, cashflow, settings pass; the signature, p1 customize tests pass. Renders: `cust-after.png`, `cust-menu.png`.
- Hand-off: the native symbols for Move to top and Move to bottom are `arrow.up.to.line` and `arrow.down.to.line`; the mockup symbol table has no outline for them, so it uses `arrow.up.circle` and `arrow.down.circle`.

## OT-16 Search: declined

- Declined for this change. The finding is an Improvement: make the search field live, with scope tokens. The toolbar magnifier is the access to search once the field has scrolled away (the pinned-search pattern), so removing it would lose a path. A live inline field replaces the sheet flow that about 60 records tests and the search recents depend on, and the scope token syntax is not defined by DESIGN.md. Recommendation for a later change: one OpenSpec change with an owner decision on token syntax, then a live field that keeps the toolbar item for the scrolled state.

## Closing checks

- `python3 tools/run-python-tests.py`: Ran 2447 tests in 153 workers; 0 failed workers; 0 import errors (the full suite, once, at the end).
- `python3 tools/color_tokens.py --check --gate`: exit 0. `token-matrix.py docs/design/mockups/root-screens.html --gate --fail-only`: Gate: 0 failure(s), 0 warning(s). No color token changed in this change.
- `./tools/openspec.sh validate fix-design-audit-overview-transactions --strict`: valid. `git diff --check 66586b65 HEAD`: clean.
- Earlier runs of the 44 root-screens test modules under parallel load showed only headless Chrome timeouts; each passed when rerun alone.
- Unrun: native Simulator, VoiceOver, real Liquid Glass, touch gestures.
