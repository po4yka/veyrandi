# Evidence

Production TDD is not applicable to this offline artifact. Node VM tests exercise templates and events. Layout is checked in headless Chrome renders (`.local-output/fix-as/`, ignored). VoiceOver, native, and real-device checks are unrun.

Declined findings are listed here with the reason.

## AS-5 and OT-03 Prototype and review text in the app layer (with AS-20)

- Red: `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_audit_oct14_as.py'` against the previous `root-screens.html` (`MOCKUP_PATH`): `test_no_app_text_names_the_prototype` listed 129 entries of `RU_COPY`, `MESSAGES`, and `ORB_STATES` (for example "Fixture response", "Preview passcode: {code}", "Settled in this preview", "Synthetic recovery session...", "Approved synthetic metric contract", "Changes apply to this browser demo only...", "Search uses the September demo ledger...", "Backed up just now in this preview"); `test_prototype_inputs_sit_in_the_review_panel_not_in_the_app` failed because the panel had no Voice sample or Receipt image row.
- Fix: 18 dead translation entries and 2 dead messages were removed. Every other entry is rewritten as product text or removed with its code (see the handoff section of 2026-10-14). The Voice sentence picker and the three sample receipts moved from the app to two review panel rows; the sample links and the passcode were already in the panel, so the app lost its copies. The 14 "In the full app, ..." placeholder sentences read as plain descriptions. Panel credits (review layer, English only) keep their words. The rule is: the app layer reads all text through `tr()` and `msg()`, so the translation tables are the app text.
- Kept on purpose (product uses, listed by name in the test): "Budget limit preview", "Change preview", "Open the preview", "Preview" (the invitation), "Restore preview", "Preview of the attachment", "PDF preview", "Preview of the file", "Period preview", "Preview check" with its Shortcuts step, "Preview fact sharing", "Fact sharing preview", "Preview reminder notification", "Reminder notification preview", "preview-only" (a delivery status), "Preparing the change preview", the batch preview of a payee rule, the budget cover preview, the AI change preview messages, the browser lines ("It opens in your browser", "The privacy policy opens in your browser", "Opened in your browser", the secure browser of a source verification), the "example.org" placeholder, and "Try an example" (a text entry helper, RU «Подставить пример»).
- Green: the same module, 2 tests. Older tests that asserted the old words changed with them: actions, periods, settings (join links, "In the full app"), signature, orbs, localization, taste_records, p1 (about 25 assertions), records (voice and receipt: they now set the panel row through `recPanel('vs-3')` and `recPanel('rcp-poor')`), matrix_comparison, recovery_entitlement, statistical_fact.
- Reversal: handoff R12 had kept "Fixture response" and "Shortened list in this preview" on purpose. The audit (AS-5) and the brief override it; the panel credits say what is simulated (docs/design/AGENTS.md Fixtures).
- AS-20: "The request prepared {count}. Nothing is saved until you apply it." (RU «Ничего не сохранится, пока вы не примените изменения.»).
- Render: `.local-output/fix-as/an-base.png`, `ai-base.png` (0 audit findings).

## AS-2 The Cash flow and Categories reports

- Red: `test_the_cash_flow_report_holds_the_block_component_in_the_mode_last_used_and_a_week_drill_in` (the report had a flat record list: no `.cash-scrub`, no `.flow-chart`, no control) and `test_the_categories_report_adds_the_strip_and_an_account_drill_in` (no `.strip`, no By account rows) in `test_root_mockup_audit_oct14_as.py`.
- Fix: see the handoff section of 2026-10-14. One older assertion changed with the finding (`test_category_lists_without_a_strip_state_the_share_basis` in signature: the Analytics report now has the strip and one basis caption).
- Green: the audit module, 4 tests; cashflow, actions, audit_oct14_ot, tiles, signature pass.
- Render: `.local-output/fix-as/rep-flow-before.png`, `rep-flow-after.png` (Over time), `rep-flow-ru.png` (Flow, RU), `rep-cat-before.png`, `rep-cat-after.png`; the render audit reports 0 findings for each. Caught on the first render: the "≈" mark stood alone above the amount in the report figures (`.cash-values span{display:block}` also matched the inner amount span); fixed in the same commit.
- The first version drew the month under every scope; a later commit (AS-6) makes it follow the Week scope.

## AS-3 Ask AI opens on configuration

- Red: `test_ask_ai_opens_on_the_conversation_and_keeps_the_settings_rows_in_settings`: the Ask AI page carried Model choice, Profile detail, Usage and limits, Periodic reviews, a route card in the lead, and "Grounded review model".
- Fix: see the handoff section of 2026-10-14. The page text of the route (who receives the data) stays on the route line; the old note "Review the selected data before you send a question." is gone from the page (the review sheet says it before every send). The dead key "On this iPhone. Nothing leaves your device." was removed.
- Green: the audit module (5 tests); p1, signature, settings, actions, localization, orbs, test_ai_session_workflows (its four controls are now opened through the Settings AI page: the `axs` helper), provider_action, design_audit_p1 and p2 pass.
- Render: `.local-output/fix-as/ai-base.png` (before, route off), `ai-after.png` (device route, L), `ai-after-xxl.png` (RU, xxL); 0 audit findings. The two suggestions and the composer are above the fold at xxL.

## AS-4 Personal facts hub

- Red: `test_the_personal_facts_hub_opens_with_a_setup_card_that_names_the_missing_basis` (no card, ten flat rows, "Unavailable" on both pages) and `test_a_profile_replaces_the_setup_card_with_the_fact` (a profile built through the real flow; the Income distribution row had no band) in `test_root_mockup_audit_oct14_as.py`.
- Fix: see the handoff section of 2026-10-14.
- Green: the audit module (7 tests); `test_statistical_fact_workflows` passes.
- Render: `.local-output/fix-as/sa-hub-before.png`, `sa-rank-before.png`, `sa-reach-before.png`, `sa-hub-after.png`, `sa-rank-after.png` (RU, xxL); the render audit reports 0 findings after the banner action rule (it reported a 21 pt target on the first render).

## AS-6, AS-18, and the critic item on the Analytics hierarchy

- Red: `test_the_week_over_week_card_leads_with_one_sentence_and_shows_nothing_when_it_cannot_compare` (the heading read "What changed in September?", three paragraphs, a second entry in Reports, the apology paragraph in the Week view) and `test_the_comparison_sheet_keeps_a_sign_with_its_amount_and_says_each_caption_once` (the sheet read "Change +€42.36", with "Second week minus first week" seven times) in `test_root_mockup_audit_oct14_as.py`. The "Change +" / "€42.36" split is a line break, so the template test also reads the CSS: `p .tab, .sent .tab, .cap .tab, .private-note .tab` is `nowrap`.
- A regression that the first version of AS-2 caused: `test_analytics_reports_keep_selected_week_scope` (composition) failed because the Cash flow report drew the month under a Week scope. The report now draws the scope (see the handoff); `test_the_cash_flow_report_of_a_week_draws_that_week` covers it (slider 14 to 20, five columns, the figures of the week, no month figure, the Flow mode sums the week, the mode last used opens).
- Older tests changed with the text: composition (the sheet no longer prints the signed change; it prints the sentence), scenarios ("did not change").
- Green: the audit module (9 tests); composition, scenarios, cashflow, audit_p3, localization, more_menu pass.
- Render: `.local-output/fix-as/an-after.png` (card), `cmp-after.png` (sheet), `cmp-before.png`, `rep-week.png` (Week report); 0 audit findings.

## AS-7 Settings values break mid-word

- Red (render audit, not a template test, because the defect is layout): `.local-output/fix-as/st-root.json` on the Settings root, EN: `word-break` on `span.v "10 categories"` (the value printed "10 categorie" and "s"). The sweep over the Settings pages added a second kind: `small "CSV, OFX, or PDF. You review every record before it is added."` ("be-fore", from `hyphens: auto` on the label column) on Import and export in EN, and three captions on Privacy and AI in RU at xxL.
- Cause: the recovery lane rule at the end of the stylesheet matched every dialog that contains an `sr-` action, and the Settings root has one; the rule sets `overflow-wrap: anywhere` and `min-width: 0` on every value. The hyphenation came from the label rule (`.grp .cell .k`).
- Fix: see the handoff section of 2026-10-14. `test_the_recovery_value_rule_does_not_reach_the_settings_root_and_captions_do_not_hyphenate` reads the stylesheet.
- Green: the render audit reports 0 findings for the 14 pages listed in the handoff (EN, and RU at xxL): `sweep.py` output, `.local-output/fix-as/sw-*.json`; the audit module passes.

## AS-8 The income chip mark

- Red: `test_the_income_chip_takes_the_positive_tone_because_no_income_category_token_exists`: `echip('income')` and `chip('income', 'Income')` referenced `var(--c-income)` in both chip styles, and the sticker face took `--fb:var(--c-income)`.
- Fix: see the handoff section of 2026-10-14.
- Green: the audit module. Color gates: see the closing checks.

## AS-9 The Face ID switch caption

- Red: `test_the_face_id_caption_follows_the_switch` (EN and RU): the caption read "Normal opening is the default. Turning this off asks for Face ID or the passcode." with the switch off and with it on.
- Fix: see the handoff section of 2026-10-14. Green: the audit module.

## AS-10 Restore shows a group header with no rows

- Re-check: the finding does not reproduce at the lane start. `stGroup` returns an empty string for a group with no cells (comment "a heading over nothing ... says nothing (audit PC-12)"), and the recovery lane's Recent backups group goes through it. The Restore page renders no heading without rows with the default backups and with `SR.backups` empty.
- Test only (green on arrival, no red phase): `test_the_restore_page_prints_no_group_header_over_no_rows` guards the page in both states.

## AS-11 Browser selects on the fact feed and the connection catalog

- Red: `test_the_catalog_and_the_fact_feed_keep_their_selects_in_one_filters_sheet`: six selects stood above the results on the catalog page, two on the fact feed page (`cn-cat-before.png`: the first result starts at 765 of 1040 pt, `sa-facts-before.png`).
- Fix: see the handoff section of 2026-10-14. Older tests that typed into the selects open the sheet first and close it (connection_workflows, matrix_empty_context, matrix_statistics, statistical_fact_workflows).
- Green: the audit module; test_matrix_empty_context, test_matrix_statistics, test_connection_workflows, test_statistical_fact_workflows, test_matrix_cancellation, test_matrix_duplicate_capture, and test_provider_action_workflows pass.
- Render: `cn-cat-after.png` (the results are on the first screen), `cn-cat-sheet.png` (RU), `sa-facts-after.png`; 0 audit findings.

## AS-12 Connections: six identical link glyphs

- Red: `test_the_connection_rows_have_six_different_marks` (one distinct mark for six rows). Fix: see the handoff section of 2026-10-14. Green: the audit module.
- Render: `cn-hub-before.png`, `cn-hub-after.png` (0 audit findings).

## AS-13 Places card has about 140 pt of empty space

- Re-check in a render: the summary state of the card was 4 lines in a 255 pt detent (`places-before.png`). The detent is the selected place state, by design (the card keeps its height).
- Red: `test_the_places_card_fills_its_detent_with_the_largest_places` (no rows). Fix: see the handoff section of 2026-10-14. Green: the audit module and the places module.
- Render: `places-after.png` (L), `places-after-ru.png` (RU, xxL); 0 audit findings.

## AS-14 Insights

- Red: `test_insights_say_new_once_list_every_insight_and_leave_status_out`: the header read "Insights3 new" beside three New marks, the list page had Subscriptions and September coverage and no Laptop plan.
- Fix: see the handoff section of 2026-10-14. Older tests changed with it: signature (the insight rows, the New marks, the hidden rows).
- Green: the audit module, signature, localization, taste_overview. Render: `ins-list.png`, `ins-root.png` (0 audit findings).

## Critic: sparkle label, "80 h" bar, negation caption

- Red: `test_the_ask_ai_button_names_itself_and_the_work_time_fact_names_its_unit`: the toolbar button was a bare sparkle; the card hero read "80 h" and the bar end "160 h paid".
- Fix: see the handoff section of 2026-10-14. One older assertion changed (signature: the bar ends).
- Render: `tb-large.png`, `tb-compact-ru.png`, `tb-compact-scrolled.png`, `tb-xxl.png`, `tb-compact-xxl.png`: the first renders found a 39 pt "More" target and a 1 to 5 pt overlap with Add at the compact width in RU (fixed with `flex: none` and the smaller compact label); the remaining `truncated` finding for the hidden inline title at compact xxL RU is the same at the previous commit (`tb-compact-xxl-head.json`).
- Declined: "A money comparison, not time lost." is a C5 negation shape, but DESIGN.md section 7 fixes this qualifier by owner decision (2026-10-04) and the Overview test guards it. Hand-off: DESIGN.md lane, if the owner wants a positive form.
- Green: the audit module, signature, localization, taste_overview, audit_p3.

## AS-15 Analytics uses three row styles below Reports

- Red: `test_analytics_below_the_reports_header_uses_one_row_style` (two card groups of cells beside the rows, four plain-icon rows). Fix: see the handoff section of 2026-10-14. Older tests changed with it: signature (the Insights rows now include Personal facts).
- Green: the audit module, signature, composition, actions, scenarios, statistical and purchase decision workflows. Render: `an-bottom.png` (before), `an-bottom-after.png`, `an-bottom-hidden.png` (0 audit findings).

## Follow-up of AS-14 and AS-15 (found by the full run of the suite)

- `test_root_mockup_taste_planning.test_analytics_insights_repeat_no_share_of_the_categories_list` still expected the "3 new" header of AS-14: it now expects no count and two rows (Subscriptions a year, Personal facts).
- `test_mockup_design_audit_p2.test_icon_glyphs_keep_their_square_size_and_identity_tile` measured the SF Symbols of the new report tiles (19 by 16 pt): an SF Symbol in a `.g.tile` now sits in a square 22 pt box.

## AS-16 Setup

- Red: `test_setup_has_a_short_intro_a_balance_placeholder_and_a_lock_cover_without_a_letter_tile` (20 words, no placeholder, the cover held the letter V). Fix: see the handoff section of 2026-10-14. One settings test keeps the product term "reporting currency" in the intro.
- Green: the audit module, settings, localization. Render: `setup1-before.png`, `setup1-after.png` (RU), `setup3-before.png`, `setup3-after.png`, `lock-before.png`, `lock-after.png`; the audit reports only the hidden toolbar titles behind the overlay (`truncated`), which the previous commit has too.

## AS-17 Review request sheet has both Cancel and a close button

- Red: `test_the_review_request_sheet_has_one_way_out_in_its_navigation` (the nav held `ait-cancel` and `close`; `rr-before.png`, and `budform-before.png` shows the same pair on the Add subscription sheet).
- Fix: see the handoff section of 2026-10-14. Scope: the sheet that the audit names. The shell option `nav.noClose` is available to the other form sheets (the list is in the handoff and in the final report).
- Green: the audit module, p1, test_ai_session_workflows, signature, settings.

## AS-19 A dangling " ·" ends the Laptop basis line

- Re-check in a render (`lap-page.png`): the page caption "monthly net pay · 160 paid hours · September ·" wrapped before its last item, so a separator ended the line.
- Red: `test_the_laptop_caption_line_never_ends_in_a_separator` (one caption line that held the qualifier). Fix: see the handoff section of 2026-10-14. Green: the audit module, signature, audit_p3. Render: `lap-page-after.png`, `lap-page-ru-after.png`.
- Known limit: a long RU caption at xxL still wraps after a separator (`capLine` joins with inline " · ").

## AS-21 Settings sub-pages push onto the tab behind the sheet

- Re-check: Settings, Connections, Personal data API closes the sheet and pushes the page `cn-api`; its back control (`cn-hub`) returned to the Connections page, but every back button said the tab behind the sheet ("‹ Planning").
- Red: `test_a_back_button_names_the_page_it_returns_to` (EN and RU). Fix: see the handoff section of 2026-10-14. Green: the audit module, actions, composition, and the connection, statistical, provider action, and automation workflow modules.
- Not changed: the Settings sheet closes when a connection page opens (one level of navigation in the prototype); a native build keeps the Settings navigation stack (hand-off).

## AS-22 The debt payoff story (verified, fixed by the Planning and Capital lane)

- Verified at the start of this lane on `75e1c3f3`: `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_audit_oct14_pc.py'` passes `test_the_debt_payoff_story_leads_with_the_debt_free_date_and_never_opens_blank` (PC-06): a neutral cover titled "Debt-free in January 2027", four short paragraphs, the payment schedule as source rows, one sentence in hidden mode, and a route to the scenario form when no plan is saved.
- Render: `.local-output/fix-as/debt-story.png` (a saved plan: cover, three paragraphs of the plan, the schedule) and `debt-story-empty.png` (no saved plan: the next step); 0 audit findings. No change in this lane.

## AS-23 Trip page

- Red: `test_the_trip_page_names_a_payee_once_and_says_no_records_yet_at_most_once` (five "no actual records yet" lines, a payee chip in the sentence, the stilted wording). Fix: see the handoff section of 2026-10-14. Green: the audit module; test_space_record_journeys and p1 pass.
- Render: `trip-before.png`, `trip-after.png`, `trip-after-ru.png`. The audit reports `clipped` on the decorative cover art in both versions (`div.cvcover`, unchanged) and, in RU at xxL, the long inline title; neither comes from this change.

## AS-25 Remove device is plain grey text for a destructive action

- Red: `test_removing_a_device_is_a_destructive_row_not_a_grey_value` (the action was on the device row as a grey value). Fix: see the handoff section of 2026-10-14. Green: the audit module, settings, localization. Render: `dev-after.png` (0 audit findings).

## AS-26 The thinking orb in the progress row

- Red: `test_the_progress_row_shows_the_thinking_orb_large_enough_to_read` against the previous page (`MOCKUP_PATH`): "the orb is at least 32 pt: 20". Fix: see the handoff section of 2026-10-14. Green: the audit module, orbs, signature.
- Render: `orb-before.png`, `orb-after.png` (reduced motion shows one early frame; the animation is not judged here). Sizes other than 20 and 64 fail in the pinned engine (`resolvePreset`), so the row scales the 64 preset down.

## AS-27 Ask AI answers: inline citations and one Details row

- Red: `test_the_answer_cites_its_claims_inline_and_keeps_the_rest_behind_one_details_row` (an Evidence pill under each claim, a Coverage toggle, and five lines after it). Fix: see the handoff section of 2026-10-14. The existing tests that read the card text keep passing because the hidden details stay in the DOM.
- Green: the audit module, p1, signature, actions, localization, readiness_ai, ai_session_workflows. Render: `ans-before.png` (about 495 pt), `ans-after.png` (about 240 pt), `ans-after-open.png` (RU, Details open); 0 audit findings.

## AS-1 and AS-24 (fixed by the Overview and Transactions lane, verified)

- `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_audit_oct14_ot.py'` passes (`test_ru_category_health_is_not_the_run_status` for AS-1, and the shared 44 pt menu row test for AS-24). `tr('Health')` in RU reads «Здоровье» and the run status uses «Состояние работы» under its own key. No change in this lane.

## Declined and hand-offs

- Declined: the critic's negation finding on "A money comparison, not time lost" (the owner decision of 2026-10-04 in DESIGN.md section 7). Hand-off to the DESIGN.md lane if the owner wants a positive form.
- Hand-off (AS-17): 18 other form sheets show Cancel and a close button together (list in the handoff); a global rule needs the tests that click `close` on those sheets to change.
- Hand-off (iPad lane): the Ask AI toolbar label and `.tb.group .ib.lbl` have no iPad rule at xxL (the Add label has one, IP-09); `ipdChartW` now returns the sheet width while `inSheetChart` runs (`SHEET_CHART`).
- Hand-off (AS-19): `capLine` joins items with inline " · ", so a long caption can still wrap after a separator; a wrap-safe separator changes the builder markup that many tests read as text.
- Hand-off (AS-21): the Settings sheet closes when a connection page opens; native keeps the Settings navigation stack.
- No file of another lane was edited. Test modules of the root mockup and of the workflow suites changed where they asserted text or controls that this lane removed (for example `test_root_mockup_audit_oct14_ot.py` for "No demo data", `test_matrix_*`, `test_ai_session_workflows.py`, `test_statistical_fact_workflows.py`, `test_connection_workflows.py`, `test_recovery_entitlement_workflows.py`); each is named in its finding.

## Closing checks

- `python3 tools/run-python-tests.py` on a scratch copy of the final tree: Ran 2616 tests in 164 workers; 2 failed workers, both Chrome timeouts under parallel load that pass alone (`test_mockup_design_audit_p2_widgets.py` and `test_mockup_design_audit_p2_catalogs.py`, rerun separately: OK). Earlier full runs of the same kind: 2612 tests, 0 failed workers (before the last three findings), and 2607 tests with two failures that the follow-up commits fixed.
- `python3 tools/color_tokens.py --check --gate`: exit 0. `token-matrix.py docs/design/mockups/root-screens.html --gate --fail-only`: Gate: 0 failure(s), 0 warning(s). The one color change is the income chip tone (`--pos` with `--on-identity`: 5.6:1 in light, above 8:1 in dark).
- `./tools/openspec.sh validate fix-design-audit-analytics-system --strict`: valid. `git diff --check 75e1c3f3 HEAD`: clean.
- Render audit: the five root screens in EN, RU at xxL, and dark: only two findings, both present at the base commit (a Capital chart point overlap in RU xxL, the space button over the search field in Transactions dark). The Settings pages in EN and RU at xxL: no `word-break`. Unrun: native Simulator, VoiceOver, real Liquid Glass, touch gestures.
