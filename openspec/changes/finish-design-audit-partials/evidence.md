# Evidence

Production TDD is not applicable to these offline HTML artifacts. Node VM tests and headless Chrome tests exercise the artifacts; each finding records its red and green runs below. Native checks, real touch behavior, and VoiceOver are not run.

## PC-26 Planning Add has no budget route

- Red: `test_planning_add_has_a_budget_route_named_by_state` (`tools/tests/test_root_mockup_finish_partials.py`): the Add chooser of Planning had no budget entry in Plan ahead.
- Fix: one `P1_PLAN_AHEAD` entry, `stCell(budMenuLabel(), { icon: 'pencil', action: 'bud-open' })`. The label is named by state with the strings that the More menu and the sheet title already use: "Edit budget" (a budget exists) and "Set a budget" (RU «Задать бюджет»; none). It opens the existing edit or create sheet. It is absent on Overview Add (second test) and, by the `isReadOnly()` guard, in a read-only space.
- Green: the module (2 tests); `test_root_mockup_audit_oct14_pc`, `test_root_mockup_budget`, `test_plan_workflows`, `test_budget_workflows`, `test_root_mockup_actions`, `test_root_mockup_localization` (123 tests together); the three chooser tests of `test_root_mockup_p1`. Render: `.local-output/fix-partials/pc26b.png` (`motion=reduced`, the render audit reports no finding).

## PC-21 (rest) Seeded account names in Russian

- Red: `test_seeded_account_names_follow_the_app_language_everywhere` against the previous artifact: Overview, Transactions, Planning, Capital, the account and record pages, the Add chooser, and the Settings default account showed Everyday, Savings, Cash, Lari account, Credit card in Russian. A scratch crawler that clicks every distinct action from the five roots (four levels, Russian, text and aria labels) found the places that the list names: pickers, filters and their tokens, transfer rows and balance lines, the statement title, subscription account cells, hidden-mode lines, Analytics by account.
- Fix: `acctLabel(name, space)` (seeded names only, demo Personal space, not a rename target) with RU copy for the five names that had none; `msg()` labels `{account}`; the other places call it. The goal summary RU message and the missing-rate message no longer carry English names.
- Green: `test_seeded_account_names_follow_the_app_language_everywhere` (46 states, EN and RU Capital check) and `test_english_names_and_typed_names_stay_as_they_are` (EN unchanged; an account renamed to Visa shows Visa in RU on Capital and Transactions). Four older tests encoded "account names stay as typed" for the seeded names and now expect the RU names (`test_root_mockup_localization` x2, `test_root_mockup_settings`, `test_root_mockup_signature` filter token test). Those four modules plus `SoftContinuityMotionTests` (three Chrome timeouts under parallel load, green alone) pass.

## PC-12 (rest) "Waiting" over a "Waiting" row

- Re-check: the Waiting page of the purchase decision (`pd-waiting`) does not reproduce the finding in any state: nothing waiting, with a waiting plan (Travel camera), EN, RU, hidden amounts. The page title, the toolbar, and the rows say Waiting once each; no heading sits over a row of its own name.
- Reproduced elsewhere: on Planning the section "Waiting" held a row "Waiting" and a row "Purchase decisions", and the section "Spending challenges" held one row "Spending challenges". That is the pair that the audit saw.
- Red (previous artifact, `test_no_planning_or_waiting_heading_sits_over_a_row_with_its_own_name` and `test_the_waiting_page_with_a_waiting_plan_has_no_repeated_heading`): "en Planning: Waiting / Waiting | Purchase decisions", "Spending challenges / Spending challenges", and the same in RU and with hidden amounts.
- Fix: `plBare` draws the rows of both blocks with no visible heading (accessible name kept). Green: both tests (EN, RU, hidden, Planning, the Purchase decisions hub, and the Waiting page with a plan).

## OT-02 (rest) Customize Overview drag handle

- Red: `test_the_customize_handle_drags_a_row_and_the_menu_moves_stay` (headless Chrome, synthetic `PointerEvent` on the handle, `motion=reduced` in EN and RU, and default motion): the order did not change after a drag.
- Fix: the Dashboard drag block (pointer events on the handle, neighbors settle aside, commit on release, `settleBlocks`); the handle is a 44 pt target. Green: the test checks that the first row dragged below the third becomes third, the rows passed move by one row height (`translateY(-58px)`), a drag of less than half a row changes nothing, the fourth row dragged to the top becomes first, the draft holds the order, no transform stays after the drop, and Move down from the row menu still works.
- Other modules: `test_root_mockup_audit_oct14_ot`, `test_root_mockup_actions` (44 tests) and the customize tests of p1, settings, and signature pass. Renders: `.local-output/fix-partials/cust.png`, `cust-ru-xxl-dark.png` (the render audit reports no finding).
- Not checked: a real finger on a device (touch scrolling against the handle, `touch-action: none`), and native `onMove`.

## AS-21 (rest) Connection pages open inside Settings

- Red: the previous test `test_a_back_button_names_the_page_it_returns_to` described the old behavior (the Settings sheet closed and the page pushed onto the tab). The new `test_a_connection_page_opens_inside_settings_and_back_returns_to_settings` failed on the previous artifact: after `cn-api` there was no dialog and the page was in the tab.
- Fix: the `HOST` block after the `UI` object (see the handoff section 2026-10-15): the hosted page is a level of the Settings sheet; `render`, `closeSheet`, `resetTransient`, and a `handleAction` wrapper changed. Checked in Node: Connections, API page, sheet Back to Connections, Back to Settings, close; a deeper catalog page with a named text Back; the RU title; a draft sheet over the page and its close returning to the page; `page-close` returning to Connections.
- Tests changed with the behavior: `screenText()` in `test_root_mockup_p1.py` reads the hosted page; the catalog filters test closes the Filters sheet before it reads the catalog row; `test_matrix_cancellation` (two tests) now expects the hosted page to stay in Settings after a draft is discarded.
- Green: `test_root_mockup_audit_oct14_as` (28), and the 794 tests of `test_matrix_cancellation`, `test_connection_workflows`, `test_provider_action_workflows`, `test_automation_workflows`, `test_matrix_duplicate_capture`, `test_matrix_sparse_charts`, `test_matrix_empty_context`, `test_statistical_fact_workflows`, `test_root_mockup_settings`, `test_root_mockup_p1`. Renders: `.local-output/fix-partials/as21.png` (Personal data API in Settings, EN), `as21-src.png` (a source page, RU, xxL, dark); the render audit reports no finding (a `truncated` report on the hidden toolbar title behind the sheet is also in the Connections level before this change).
- Not checked: a native `NavigationStack`, and Escape and the backdrop tap on a hosted level in a browser (they run `closeSheet` and the Back action, which the tests cover).

## AS-19 (rest) Hand-written dotted captions

- Red (previous artifact, `MOCKUP_PATH`): `test_every_dotted_caption_uses_the_wrap_safe_parts` lists the captions that hold a dot with no `capLine` parts (Overview, its hidden and empty states, Transactions hidden, the Capital snapshot and Net worth change, the record page, the Assets and Liabilities sheets, the Estimate detail, Cash flow daily records, the month grid, the Analytics report, the comparison basis), and `test_no_hand_written_caption_line_starts_or_ends_with_a_separator` failed at the Overview caption at xxL compact ("Difference · 1–24 Sep · in progress · Estimate": a line ended with "·"). The widgets: a scratch Chrome measure over `.wc` found Budget ("Sep · Remaining · 6 days left"), Net worth, and Accounts incomplete captions with a line that ends with the dot, at L and xxL in EN and RU.
- Fix: `capHtml()` in the root mockup (the same parts as `capLine`) at about 20 caption sites; `dots()` in the widgets mockup, with the `.capsep` rules, a split of messages that hold their own " · ", the list count as a part, and the Net worth Estimate as a part. The widget separator text stays " · ", so the caption text content is unchanged.
- Green: the three new tests (13 root states in EN and RU markup, 13 states x 3 variants in Chrome for the line check, six widget fragments); a scratch crawl of every distinct action to depth 3 in EN and RU finds no `.cap` with a bare dot. Existing modules: `test_widget_mockup_*`, `test_widgets_audit_oct14`, `test_upcoming_*`, `test_calendar_audit_oct14`; the stale small Budget bar test (`caption within two lines`) failed after the first widget change (a message with its own dot became one part) and passes after the split.
- Not done: the `.dot` before the update time stays as it was (it hides itself when its time wraps).

## Currency control of the amount block

- Red: the render audit of `upcoming-calendar.html#view=calendar&add=filled`: `small-target` for `button.cur "Currency: EUR"`, 33.8 x 36 pt (`cur-before.json`). The root record sheet control (`.rec-cur`) is 56 x 52 pt and has no finding.
- Fix: `.amt-entry .field .cur::after` is a 44 pt region (10.5 pt left, 6 pt above, 2 pt below, so it overlaps neither the input nor the service link); the field no longer clips. `cur-after.json` and `cur-ru.json` (RU, xxL, dark) have no finding for the control.
- Green: `test_the_currency_control_of_the_amount_block_has_a_44_pt_target_with_the_same_visual_size` (three fragments: the hit region is at least 44 x 44 pt, the control is under 44 pt high and has no fill).

## Closing checks

- `python3 tools/run-python-tests.py` (once, after all seven commits): 2716 tests in 170 workers; 12 failed workers. Three were real and are fixed in the commit "test: read caption parts as text (AS-19)": the places lead, the hidden Overview caption, and the hidden Transactions lead read a caption whose separator now follows a no-break space, and one test read `p.cap`. The other failures were headless Chrome launch errors under parallel load (other lanes render at the same time); each passed when rerun alone: `test_chrome_cleanup_failures`, `test_chrome_profile_isolation`, `CapitalTargetTests`, `GlassEffectsTests`, `test_root_mockup_audit_oct14_ip`, the review settings test of `test_root_mockup_audit_p2`, `SoftContinuityMotionTests`. `test_mockup_design_audit_p2_calendar` and `test_mockup_design_audit_p2_widgets` had two Chrome launch errors in one slow run and passed in the full run.
