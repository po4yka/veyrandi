# Evidence

Production TDD is not applicable to this offline artifact. Node VM tests exercise templates and events. Layout is checked in headless Chrome renders (`.local-output/fix-pc/`, ignored). VoiceOver, native, and real-device checks are unrun.

Declined findings are listed here with the reason.

## PC-01 Record payment date clause

- Red: `test_record_payment_for_an_undated_stage_has_no_date_clause` (`python3 -m unittest discover -s tools/tests -p 'test_root_mockup_audit_oct14_pc.py'`): the sheet for the undated Tbilisi trip stage read "Settles the planned payment: Tbilisi trip, due 0 undefined." (the occurrence key of an undated stage is `open`, and `recDay('open')` has no day).
- Fix: `recPlanLinkMarkup` prints the due clause only for an ISO date. An undated stage uses the new message `recSettlesOpen` ("Settles the planned payment: {name}." and the RU form).
- Green: the same module, 1 test; `test_root_mockup_localization` 13 tests.

## PC-25 and critic: scrolled Capital under the status bar

- Re-check: the audit frame `base-capital-light-mid.png` is a mid-fade frame. `.edge` (the band under the status bar and toolbar) faded in by a 0.2 s timer, so a jump to a far offset showed the section header crisp under the status bar for the first frames. Steady-state renders at scroll 620, 760, and 820 (`.local-output/fix-pc/cap-before*.png`) already show the band.
- Red: `test_the_scroll_edge_is_full_as_soon_as_the_page_has_scrolled_far` (headless Chrome): the computed `.edge` opacity one frame after a jump to 820 pt was 0.
- Fix: the band opacity follows the scroll distance (`--edge-o`, 0 at 8 pt, 1 at 24 pt) and has no timer. Green: the same module, 2 tests; `test_root_mockup_state` 6 tests.

## PC-02 Renewal calendar cents

- Red: `test_the_renewal_calendar_rounds_whole_units_half_even_and_does_not_cut_cents`: the tile for €62.87 showed €62 (a regex removed the cents) and €65.87 showed €65.
- Fix: `svWhole` rounds once to a whole unit, half-even (DESIGN.md section 4: 65.87 shows as 66, a whole-unit figure has no "≈"). The spoken tile label keeps the exact amount. EN and RU.
- Green: the same module, 3 tests; `test_root_mockup_sub_viz` 10 tests.

## PC-03 Subscription yearly figures

- Red: `test_every_yearly_subscription_figure_names_its_basis`: the Planning block read "€787.44 / year" over the 12-month plan, the list page had no total, the detail showed "Cost a year €155.88" next to the list's €188.88, and the review said "€155.88 a year".
- Fix: one basis everywhere, the next 12 months with the known price changes. The Planning block and the Active group of the list say "next 12 months" beside their total; the detail shows "Next 12 months" and, only when a price change makes them differ, "At today's price" (RU «По сегодняшней цене»); the review rows and the Could save foot use the same figure ("save €188.88 over the next 12 months"). `swPerYear`, `swSaveFoot`, and `plSubsYear` changed; `.gh small` inherits the header size.
- Green: the same module, 4 tests; `test_root_mockup_sub_*` 37 tests; `test_root_mockup_taste_planning` 11 tests. Five older tests that asserted "/ year", "Cost a year", and "€155.88 a year" changed with the text (taste_planning, p1, signature, sub_setup, sub_track). Render: `.local-output/fix-pc/sub-list-xxl.png`, `plan-sub-ru.png`.

## PC-04 Plan requirements

- Red: `test_plan_requirements_are_a_count_with_a_list_not_one_long_value`: the Tbilisi trip plan showed one value of seven requirements joined with semicolons; no cell opened a list.
- Fix: the Completion requirements cell shows "7 open requirements" (RU plural forms) and opens a sheet with one row for each requirement (`px-gaps`). A plan with no open requirement keeps "Requirements met".
- Green: the same module, 5 tests.

## PC-05 Debt detail repayment timeline

- Red: `test_debt_detail_shows_the_next_planned_payments_and_no_zero_parameter_rows`: the Family loan page led with a parameter table (Direction, Principal, Interest €0.00, Fees €0.00, Overpayment credit €0.00, Repayment priority 1000, Payment pause None) and had no timeline (DESIGN.md section 5 requires one).
- Fix: a "Next payments" group under the hero lists the planned payments at the minimum payment, monthly from the planned date (six rows of €250.00, 15 Oct to 15 Mar; a seventh and later steps fold into "N more"), with the line "Planned payments do not change the remaining amount." The Debt basis group keeps only figures that differ from a default (the minimum payment, a pause, a non-zero interest, fees, or credit, Direction for a receivable). Priority stays a term of the edit form. In hidden mode only the minimum payment row remains.
- Green: the same module, 6 tests; `test_capital_life_workflows` 32 tests. Render: `.local-output/fix-pc/debt-after.png`.

## PC-06 Debt payoff story (the Capital side of AS-22)

- Red: `test_the_debt_payoff_story_leads_with_the_debt_free_date_and_never_opens_blank`: with no saved plan the page was blank; with one it led with "€0.00 Estimated interest" over a parameter table.
- Fix: the page follows the story rules of DESIGN.md section 7: a neutral cover titled "Debt-free in January 2027" (RU «Долг погашен: январь 2027»; "Debt remains after the plan" when the horizon ends with a balance), four short paragraphs (what the plan pays and over how many months, interest or none with "≈", the payment order, what remains), a stale-source paragraph when the debts changed, then the Payment schedule as source rows. Hidden mode keeps the cover and one sentence. With no saved plan the page says so and offers "Run a repayment scenario".
- Green: the same module, 7 tests; `test_capital_life_workflows` 32 tests. Render: `.local-output/fix-pc/payoff-after.png`.
- Hand-off: AS-22 lists the same page for the Analytics lane; this commit covers the story page itself.

## PC-07 Envelope row target

- Red: `test_an_envelope_row_opens_the_limit_not_a_placeholder`: an envelope row had no route, so it opened the sheet "Read-only demo detail. Changes to this item are not included in this preview."
- Fix: a writer's row opens Edit budget on that envelope (`env-edit`, the same sheet as the budget editor, with the Limit field); a viewer's row opens a sheet with Limit, Spent so far, and Over the limit or Left in the envelope (`env-view`). The hidden-mode rows keep their private route.
- Green: the same module, 8 tests; `test_root_mockup_taste_records` 11 and `test_root_mockup_budget` 7.

## PC-08 Cash account hero

- Red: `test_a_mixed_currency_account_leads_with_its_converted_total`: the Cash hero read "€140.00" (the EUR unit only) although the account holds €140.00 and ₾50.00.
- Fix: for an account with two units, the hero is their converted total with the estimate mark ("≈ €157.50"), the caption says Estimate once with an Info button to the valuation basis, and the units stay as rows under Currency units. A single-currency account keeps its own unit as the hero.
- Green: the same module, 9 tests; `test_root_mockup_capital` 8 tests.

## PC-18 Planning lead repeats its figure

- Red: `test_the_planning_lead_states_the_overshoot_once_and_the_pace_in_the_chart`: the lead stated the overshoot twice (hero −€107.72 and the chart callout "Over €107.72"), the callout did not label the amount ahead of even pace that DESIGN.md section 5 asks for, and nothing connected "€114.62 above envelope limits" to the hero.
- Fix: over the limit the callout reads "€187.72 ahead" (RU «187,72 € быстрее»), with the warning symbol kept; its accessible label adds the ahead amount. The Envelopes block adds one line under its rows: "The envelopes over their limits add up to €114.62. The others have €6.90 left, so the budget is €107.72 over." It shows only when the three figures reconcile.
- The earlier taste test (MA-4) required the callout to state the overshoot; DESIGN.md section 5 wins, so `test_root_mockup_taste_planning` and the signature test now expect the ahead amount, with the same strength.
- Green: the same module, 10 tests; `test_root_mockup_taste_planning` 11; the signature caption test. Render: `.local-output/fix-pc/plan-lead.png`.

## PC-09 Plan detail repeats the price and drops the estimate word

- Red: `test_plan_detail_marks_the_estimate_once_and_does_not_repeat_the_price`: the Laptop plan showed the hero "€1,600.00" with no mark and no state word, and the price appeared seven times (hero, the sentence twice, the Estimate cell, Still to pay, Shortage, the stage, the component, plus "1 × €1,600.00").
- Fix: the hero of an estimated plan carries "≈" and its caption names the state word (Estimate; Quoted or Range for the other two). The Estimate group is one cell that holds the source, the range, and the confidence, not the amount again. Shortage shows its figure only when it differs from Still to pay. The sentence says "Nothing is paid yet. €1,600.00 is still to pay." when nothing is paid. A component with quantity 1 does not repeat "1 × price". A plan row marks the figure with "≈" and no longer says Estimated under it; Quoted and Range keep their words. The price now appears five times.
- Follow-up of PC-07 in the same commit: the envelope handlers carry the budget lane prefix (`bud-open-env`, `bud-view-env`), which `test_action_handler_keys_are_unique_and_the_lane_keys_carry_its_prefix` requires. The full `test_root_mockup_p1` run found it (551 tests, 5 failures; the other four asserted the old estimate text and changed with PC-09).
- Green: the same module, 11 tests; `test_root_mockup_p1` re-run for the five failed tests (all pass); `test_plan_workflows` 21; `test_purchase_decision_workflows` 17.

## PC-10 Affordability scenario

- Red: `test_the_affordability_scenario_leads_with_the_answer_and_plain_words`: the scenario page led with the hero state "Incomplete", named rows "Known projection minimum", "Balance floor", "Largest floor shortfall", and "Coverage gap", and listed "Debt commitment dates are missing · Family loan" while Capital shows the next Family loan payment on 15 Oct.
- Fix: the lead states the answer in a sentence ("The result needs more input: 1 input missing.", or whether the balance stays at or above the balance to keep, or by how much it falls below, or that the data changed). Plain names: Lowest balance, Balance to keep (also the form field), Largest shortfall, Monthly amount needed, Scenario inputs, Missing input (RU copy added). A debt with a minimum payment and no saved plan now contributes its planned payments (the debt timeline of PC-05) to the forecast, so it is no longer a gap; the Laptop payment date stays a real gap.
- Green: the same module, 12 tests; `test_plan_workflows` 21.

## PC-12 Empty and duplicate headings

- Red: `test_no_page_prints_a_heading_over_nothing_and_manage_commands_sit_in_the_more_menu`: the Family loan page printed "Settlement history" over the Edit and Archive cells, and the Purchase decisions hub printed "Outcomes" over nothing.
- Fix: `stGroup` returns nothing for a group with no cell (one cause: a heading over nothing, or an empty box). Record management moved out of the page: the lf detail pages (goal, debt, investment, asset valuation, job, business, list, habit, item) have a More menu with Edit and Archive or Restore (DESIGN.md section 4), and the two cells under the page are gone.
- Not reproduced: the audit names "Waiting over a Waiting row". On the Waiting page (`pd-waiting`, empty and with a plan) the title, the toolbar, and the rows show "Waiting" once each, so no change was made for that part.
- Green: the same module, 13 tests; `test_capital_life_workflows` 32 (three journeys now open the menu before Edit).

## PC-11 Detail pages as answers

- Scope: the goal and job pages and the secondary-grey values. The debt page was reworked for PC-05, the plan page for PC-09, and the scenario page for PC-10.
- Red: `test_goal_and_job_pages_answer_before_they_list_parameters` and `test_the_value_of_a_capital_record_row_is_content_not_a_secondary_note`: the Emergency fund page showed Target, Remaining, Overfunding €0.00, Linked savings account None, and Image filename None with no progress (Planning shows 60 %); an empty job showed Gross estimate, Recorded receipts, and Difference as three zeros; the row values used the secondary label color.
- Fix: the goal page opens with "60% of €5,000.00 is funded. €2,000.00 to go." and a track; it keeps Overfunding and Linked savings account only when they hold a value, and the image filename stays in the edit form. An empty job says "No shifts or receipts yet. Record a shift to see the estimate." instead of three zeros. On the capital record pages the row value uses the label color (`.lf-page`).
- Green: the same module, 15 tests; `test_capital_life_workflows` 32. Render: `.local-output/fix-pc/goal-after.png`.

## PC-13 Charge stream dots (and the same defect for the price-change mark)

- Red: `test_charge_stream_marks_are_round_and_not_stretched` (headless Chrome): a charge dot measured 18 × 6.8 px (a circle in a `preserveAspectRatio="none"` viewBox).
- Fix: the dots and the price-change triangle are HTML marks positioned by percent over the row (`.sv-dots`, `.sv-tick`, `.sv-chg`), at 5 or 7 px and a 6 px triangle; the stretched svg keeps only the gridlines and the span bar, which are rectangles and lines. In the root mockup the other `preserveAspectRatio="none"` svgs hold rectangles (estimate stripes, By type columns), a pace line, and a line with HTML end marks, so they draw no ellipse. The three calendar-mockup uses (WC-03) belong to the widgets lane.
- Green: the same module, 16 tests; `test_root_mockup_sub_viz` 10. Render: `.local-output/fix-pc/stream-after.png`.

## PC-14 Radial plot

- Red: `test_radial_plot_labels_are_44_pt_targets_and_its_ticks_scale_with_the_text` (headless Chrome, normal and xxL) and `test_the_radial_readout_does_not_name_one_of_several_equal_months_as_the_largest`: the spoke labels were 32 × 32 pt, the ring ticks were svg text at 10 px that did not follow the text size, and the readout said "Largest in November: €65.87" although 11 of 12 months cost €65.87.
- Fix: the labels are 44 × 44 pt targets; the ring ticks are HTML text (12 pt, 15 pt at xxL, with a halo) positioned over the plot; the readout says "11 months share the largest amount: €65.87" (RU «Наибольшая сумма в 11 месяцах») when months tie, and names a month only when one month is the largest. The calendar mockup fixed WC-23 in its own file by font size and declined the sentence because its maximum is unique; the root fixture has a tie, so the sentence changes here.
- Green: the same module, 18 tests; `test_root_mockup_sub_*` 37 (one expected readout changed with the sentence). Render: `.local-output/fix-pc/radial-after.png`.

## PC-15 Capital records page converted amounts

- Red: `test_converted_positions_on_the_capital_records_page_carry_the_estimate_mark`: Cash showed €157.50 and Lari account €822.50 (both converted from lari) with no mark, and the net worth hero that sums them had none.
- Fix: a position built from a non-EUR balance or a non-EUR debt carries "≈" before its figure, and the net worth hero carries the mark when any position is converted (owner decision 4). A euro account has none.
- Green: the new test passes; the module of this lane passes.

## PC-16 Debts on Capital and on the debt list

- Red: `test_a_debt_looks_the_same_on_capital_and_on_the_debt_list`: the Capital Debts header had no total, and the debt list showed a bare row ("Family loan €1,500.00") without the icon or the next payment that the Capital row shows.
- Fix: the Capital Debts header carries the liabilities total; a debt row on the debt list has the same icon and the same line ("Next €250.00 on 15 Oct · 6 left", from the planned payments of the debt timeline) as the Capital row.
- Green: the new test passes; `test_capital_life_workflows` 32.

## PC-17 Envelope status wording

- Red: `test_the_envelope_status_uses_the_design_wording`, run against the previous commit's artifact (`MOCKUP_PATH`): the Groceries row read "Ahead · ≈ €243.10 of €250.00", while DESIGN.md section 5 words the state "Ahead of even pace".
- Fix: the row reads "Ahead of even pace · ≈ €243.10 of €250.00" (RU «Быстрее равномерного темпа»).
- Green: the new test passes.

## PC-19 Subscriptions list search

- Red: `test_the_subscription_search_is_the_plans_search_pill`: the list used a plain `rec-field` label with an unstyled input.
- Fix: the list reuses the Plans search pill (`.px-search`, magnifier, placeholder "Search subscriptions", 44 pt) with the same input id, so typing still filters the groups without a redraw of the field. Render: `.local-output/fix-pc/sublist-pill.png`.
- Green: the new test passes; `test_root_mockup_sub_*` 37.

## PC-21 Russian fixtures

- Red: `test_russian_fixtures_use_russian_names_and_a_price_quote_is_not_an_offer`: in Russian the Planning screen showed "Weekly groceries", "Rent", "Gym", "Music streaming", "Video streaming", and "Mobile plan", and "Quote" read «Предложение».
- Fix: a seeded fixture name (a seeded planned payment, a seeded subscription, a seeded plan) shows in the app language through `tr()` in the Upcoming rows, the Repeating payments rows, the subscription rows, the subscription page chip, and the occurrence sheet; a name a person typed shows exactly as typed (DESIGN.md section 2). New RU copy: «Продукты на неделю», «Музыкальный сервис», «Видеосервис», «Мобильный тариф» (Аренда, Спортзал, Интернет, and Облачное хранилище existed). "Quote" is «Предложение продавца».
- Not changed: account names (Everyday, Credit card, Lari account), which a person names, and the detail line of a subscription row that carries the account.
- Green: the same module, 23 tests; `test_root_mockup_localization` 13 (two assertions changed with PC-07 and this fix: the envelope row opens the limit sheet that shows the spent amount, and the occurrence sheet shows «Интернет»); `test_root_mockup_audit_oct14_ot` 30; `test_root_mockup_sub_*` 37.

## PC-22 Month grid summary

- Red: `test_the_month_grid_total_names_the_days_it_covers`: the sheet titled "September 2026" showed "€54.99 Planned · 2 items", but planned items cover only the next 14 days (24 to 30 Sep).
- Fix: the caption names the covered days: "Planned · 24–30 Sep · 2 items" (RU «Запланировано · 24–30 сент. · 2 платежа»); in October it reads "1–7 Oct". The Recorded view keeps its caption.
- Green: the new test passes; `test_root_mockup_signature -k month` 2.

## PC-23 Paid from rows

- Red: `test_paid_from_rows_use_the_account_icons`: the Paid from rows of the subscription review used the SF "tag" glyph for every account.
- Fix: each row uses the icon of the account itself, as Capital draws it (bank for Everyday, card for Credit card; a typed account uses its kind icon).
- Green: the new test passes; `test_root_mockup_sub_track` 12.

## Critic: Capital chart labels

- Red: `test_the_net_worth_chart_marks_the_open_month_and_does_not_label_the_band_by_name_alone`: the chart printed "+€530 … +€2,076" with no unit and the word "Liabilities" on the net worth band, so the band read as a series.
- Fix: the label of the open month reads "+€2,076 so far" (RU «+2 076 € пока»); the unit "change per month" stays named once in the legend under the chart ("labels give the change per month"); the band label is dropped, because the legend already names the band and a figure in the band would be one point of a changing series (the critic allowed "Owed €1,920 or drop it").
- Green: the new test passes; `test_root_mockup_capital` 8 (two expectations changed with the labels).
- Hand-off: `docs/design/index.html` holds its own gallery copy of the pace chart (`galPace`); `test_design_index_charts.test_root_drawings_and_gallery_drawings_are_the_same_markup` fails on the over-limit label of PC-18 until that copy gets the same label and aria text.

## Critic: Capital labels

- Red: `test_capital_labels_name_their_noun_keep_the_hierarchy_and_put_the_date_in_the_caption` and `test_a_group_label_is_not_smaller_than_the_section_titles_under_it` (headless Chrome): the debt line read "Next €250.00 on 15 Oct · 6 left", the group label "Assets" was 13 pt above 20 pt section titles, and "As of 24 Sep" sat on the title row under the Add capsule.
- Fix: the line reads "· 6 payments left" (RU «осталось: 6 платежей») on Capital and on the debt list; the group label is 22 pt bold (26 pt at xxL) and the section titles under a group are 17 pt (20 pt at xxL); the as-of date moved into the caption ("Net worth · Estimate · As of 24 Sep"), in the normal and the hidden lead.
- Green: the three new tests pass; `test_root_mockup_capital` 8. Render: `.local-output/fix-pc/cap-labels.png`.

## Critic: Planning copy (partly declined)

- Done: "2 of 2" under the Plans block. A count shows only when it cuts the list ("3 of 5 · largest first" stays on Subscriptions). Red: `test_a_plan_count_shows_only_when_it_cuts_the_list`; green: the same module and `test_root_mockup_p1 -k PlansScreenTests` (26). This change landed in the commit of the Capital chart (`8c8ee607`) by a staging mistake; the code and the test are in that commit.
- Declined: "Planned, not paid" on every planned row. The line "{Category} · Planned, not paid" is the recorded decision MA-3 of the taste audit (root handoff, 2026-10-12), and `test_root_mockup_taste_overview` and `test_root_mockup_audit_p3` hold the root and the calendar mockup to the same line. Dropping it in the root alone would split the contract; it needs a decision that covers both mockups.
- Declined: "Next: Assign money". DESIGN.md section 4 lists "optional progress and next action" for a plan row, so the next action is a designed part of the row.
- Declined: "Even pace" as a bare label. DESIGN.md section 5 says the block states the even-pace amount once, outside the sentence, which is what the label and figure do.

## PC-26 Planning Add

- Red: `test_planning_add_offers_the_plan_entries_before_the_record_extras`: the Add chooser of Planning listed Drafts, Repeat recent, and Templates first and put "Plan ahead" (New purchase, Subscription, Check a purchase) below the fold at character 418 against 140 for Drafts.
- Fix: on Planning the Plan ahead group comes right after Other sources, before the record extras. The group already held the plan, subscription, and purchase-check entries; no entry was added.
- Not added: a budget entry. A budget is created from the empty Planning state and edited from the More menu; the audit names it, but the Add chooser has no budget route today and a new route is a product decision.
- Green: the new test passes; `test_plan_workflows` 21; the chooser tests of `test_root_mockup_p1` (4).

## PC-16 follow-up: the Debts header total is declined

- `test_root_mockup_taste_planning.test_capital_shows_each_total_and_the_as_of_date_once` (a decision of the taste audit of 2026-10-12, and the first priority of this audit: each figure once per screen) requires that the only section of Liabilities does not repeat the group total that the lead shows. The audit asks for a total on the Capital Debts header; that conflicts, so the header total of the PC-16 commit is removed and the rest of PC-16 stays (the same icon and next-payment line on Capital and on the debt list).
- The adapted test in this lane asserts the header carries no amount.

## PC-27 Upcoming selection

- Red: `test_upcoming_opens_on_the_next_day_with_payments`: Upcoming opened with Thu 24 Sep selected (today, no payment), so the first content was "No planned payment on this day".
- Fix: the selected day is a person's pick, or by default the next day that holds a planned payment (Sat 26 Sep). Today keeps its marker; picking Thu 24 Sep still shows the empty-day message; a reset returns to the automatic selection. The seeded Weekly groceries on 26 Sep is the first content, so the fixture needed no extra row.
- Green: the new test passes; `test_root_mockup_audit_p3` 7; `test_root_mockup_taste_overview` 18. Render: `.local-output/fix-pc/agenda-after.png`.

## PC-28 Plans page

- Red: `test_the_plans_page_puts_search_and_filters_in_one_row`: the page stacked the search pill, a Filters cell, and the segmented control above two plans.
- Fix: the Filters control is a 44 pt button at the end of the search row (it keeps the `px-filters` action, a label, and a tint when a filter is active); the separate Filters cell is gone and Clear filters shows only while a filter is active. The segmented control stays: the page has Purchases and Expenses.
- Green: the new test passes; `test_plan_workflows` 21 (the search, filter, and clear journeys). Render: `.local-output/fix-pc/plans-after.png`.

## PC-29 Price history step

- Red: `test_every_price_step_names_its_date`: the price chart of a subscription labeled its steps "€12.99" and "€15.99", with no day for the change.
- Fix: a step after the first reads "€15.99 · 22 Nov" (RU «22 нояб.»). The first step starts at the subscription start, which the Terms rows below the chart already name.
- Green: the new test passes; `test_root_mockup_sub_*` 37. Render: `.local-output/fix-pc/price-after.png`.

## PC-30 Empty capital lists

- Red: `test_an_empty_capital_list_names_the_next_step_and_hides_the_archive_toggle`: an empty Jobs list showed an "Include archived" toggle over "No records yet." and nothing about what to do.
- Fix: the toggle shows only when the list holds an archived record. The empty state keeps "No records yet." and adds one sentence for each of the nine kinds (for jobs: "Add a job to estimate pay from shifts."; RU «Добавьте работу, чтобы оценивать оплату по сменам.»).
- Green: the new test passes; `test_matrix_empty_context` 6 (the nine empty contexts still read "No records yet"); `test_capital_life_workflows` 32.

## Sticker chip edge and one baseline (hand-off of the catalogs lane: CC-09, CC-19)

- Root has both defects. Red: `test_every_root_chip_style_sits_on_the_baseline_of_its_sentence` (headless Chrome, text baseline measured from the font ascent, the method of the catalogs test): the sticker chip text sat 0.75 px above the sentence baseline, the flat category chip 2.2 px, and the flat entity chips 1.56 px (tolerance 0.6). `test_the_white_sticker_pill_on_paper_has_a_drawn_edge_in_light_and_dark`: the white pill on the Paper lead (255 over 242, 247) had `box-shadow: none`.
- Fix: every chip style uses the offsets that measure 0.00 (sticker and capsule styles 0, flat entity chip 0, the original flat chip -0.176em); the sticker pill and the capsule styles draw a 0.5 pt inset edge from `--sep` (`--chip-edge`), and in dark mode from 30 percent of the label color, because the dark separator is 1.1:1 against the pill. Edge against pill 1.87 and against ground 1.67 in light; at least 1.2 and 1.4 in dark (the thresholds of the catalogs test).
- Green: both new tests pass. Render: `.local-output/fix-pc/chip-after.png`.

## Lari sign span (hand-off of the catalogs lane: CC-18)

- Red: `test_every_lari_sign_is_its_own_span_with_the_system_font_and_a_gap` (headless Chrome): on Capital the signs of "+ ₾50.00" and "₾2,350.00" were bare text in Geist-based runs, so the browser took the glyph from a fallback font and it touched the digit.
- Fix: `lariWrap` splits each text node that holds the sign into `<span class="lari">₾</span>` (the same markup as the catalogs) after every render, and a MutationObserver on the stage does the same for a sheet or field patched later (it skips svg text, options, and text areas). `.lari` uses the system font and a .08 em gap before the digits (the catalogs values). All lari signs come through the one symbol table, so no formatter changed, and `textContent` is unchanged. The Node harness has no tree walker, so it keeps plain text.
- Green: the new test passes (the Capital page, and the Cash account page after a render). Render: `.local-output/fix-pc/lari-after.png`.

## Hidden summary sentences (hand-off of the catalogs lane: CC-12)

- Red: `test_the_hidden_summary_sentences_are_full_sentences_in_english_and_russian`: the hidden Overview line read "Cash flow for 1–24 Sep. Amounts are hidden." (a fragment, then a statement), RU «Движение денег за 1–24 сент.: суммы скрыты.»; Capital and Planning had the same shape.
- Fix: one full sentence each, with a subject and a verb, that names the subject and states that amounts are hidden (DESIGN.md section 4): "Amounts are hidden, so the cash flow for 1–24 Sep is not shown." (RU «Суммы скрыты, поэтому движение денег за 1–24 сент. не показано.»), the same form for the net worth as of 24 Sep, and for Planning "Amounts are hidden, so the spending against the limit through 24 Sep is not shown. 6 days left." The sentences show no amount, sign, direction word, or entity chosen by rank.
- Green: the new test passes; `test_root_mockup_audit_p3` 7 and `test_root_mockup_capital` 8 (their old strings changed with the sentences).

## Owner decision 4 on the Capital hero (not an audit finding)

- Red: `test_the_capital_hero_carries_the_estimate_mark`: the Capital hero (net worth, an estimate that sums a converted lari balance) had no "≈", while its caption says Estimate once and its sentence and figures carry the mark.
- Fix: the hero carries the mark when the net worth is an estimate (some account converted) and is not incomplete.
- Green: the new test passes; `test_root_mockup_capital` 8 and `test_root_mockup_taste_planning` 11.

## Closing checks (6.1)

- Whole suite: `python3 tools/run-python-tests.py` on a scratch snapshot of the worktree (the worktree has no Swift tree in the snapshot, so six Swift-source modules fail there for that reason: `test_app_identity`, `test_code_quality`, `test_color_asset_parity`, `test_component_crosswalk`, `test_verify_project`, `test_verify_coverage`; each was rerun alone in the worktree and passes). The first snapshot run (after PC-12) found three real failures that were fixed (the localization envelope and occurrence assertions, the records and status label assertions); the final run (2,588 tests) found two real failures: the two calendar tile tests of `test_root_mockup_signature`, which expected today as the default selection (fixed with PC-27; the 12 tests of the class pass), and `test_design_index_charts.test_root_drawings_and_gallery_drawings_are_the_same_markup`.
- Hand-off that leaves that last test red: `docs/design/index.html` `galPace()` is a gallery copy of the root pace chart. For the over-limit state it must read the label `${galFmt(b.spent - paceAmount)} ahead` (the root shows "€187.72 ahead") in place of `Over ${galFmt(delta)}`, and its `aria-label` must end ", €187.72 ahead of even pace" after "over the limit by €107.72". The root drawing and the gallery drawing are then equal again.
- `test_root_mockup_audit_oct14_pc` (this lane): 39 tests pass. `test_root_mockup_audit_oct14_ot` (the Overview and Transactions lane): 30 pass.
- `python3 tools/color_tokens.py --check --gate`: no output, exit 0. `token-matrix.py docs/design/mockups/root-screens.html --gate --fail-only`: Gate: 0 failure(s), 0 warning(s).
- `git diff --check` clean; `./tools/openspec.sh validate fix-design-audit-planning-capital --strict`: valid.
- Unrun: native Simulator, VoiceOver, device layout. A test run under load had Chrome timeouts only when the machine ran other lanes; none remained in the final run.
