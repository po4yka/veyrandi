# Evidence

Production TDD is not applicable to these offline artifacts and contract documents. Node VM tests exercise templates and events; layout is checked in headless Chrome renders (`.local-output/apply-decisions/`, ignored). VoiceOver, native, and real-device checks are not run.

## 1.1 Work-time qualifier (decision 12)

- Red: the guard tests still named the old words (`test_root_mockup_audit_p3`, `test_root_mockup_signature`, `test_root_mockup_taste_overview`, `test_root_mockup_audit_oct14_as`). They were changed to "Shown in money terms" and the RU «Показано в денежном выражении» first, then the mockup text changed (`root-screens.html`: 5 EN qualifier strings, the RU pair, the story basis, the purchase check line, the Compare plans help).
- Green: the four modules above (7, 149, 18, and 28 tests) and `test_design_index*.py` (79 tests) pass.
- DESIGN.md section 7 keeps the owner decision of 2026-10-04 and adds the decision of 2026-10-15. The purchase decision documents (`screen.md`, `calculation-rules.md`), `f-260-purchase-check.md`, the design index, the decision log, and the root handoff carry the new words. The audit report `plans/design-audit-2026-10-14.md` and the archived changes quote the old words as history and stay as they are.

## 1.2 Planned rows (decision 13)

- Red: the old line assertions were changed first (`test_root_mockup_audit_p3` agenda rows, `test_root_mockup_taste_overview` one planned row line in the root and the calendar, four tests of `test_root_mockup_records`: the agenda, the state filter, another space, the plan form). Run on the old mockup text they fail; the first run on the new text failed the four records tests and the p3 test, which named the old words, and they were rewritten to the new contract.
- Green: `test_root_mockup_audit_p3` (7), `test_root_mockup_taste_overview` (18), `test_root_mockup_records` (455; the four changed tests rerun alone, then green), `test_root_mockup_p1`, `test_root_mockup_settings`, `test_root_mockup_signature` (149), `test_root_mockup_composition`, `test_root_mockup_audit_p2`, `test_root_mockup_audit_oct14_as`, `_ot`, `_pc`, `_ip`, `test_mockup_design_audit_p2`, `_p2_calendar`, `_p2_widgets`, `test_upcoming_mockup_*`, `test_calendar_audit_oct14`, `test_design_index*`, `test_mockup_review_scripts`. The calendar module failed once with a Chrome `PermissionError` while three other lanes ran browsers, and passed on rerun.
- Design: one caption (`plannedCap()`, class `list-cap`) above each list of planned payments: the Overview Upcoming block (also hidden mode), the Planning agenda (once, above the day groups), the Upcoming list page, the month sheet list in the Planned view, the Planning page of another space, the hidden Planning block, and a Transactions result that holds planned rows only. A planned row shows the category only. `row()` has a new `spoken` option so that the accessible name still reads "Weekly groceries, Sat 26 Sep · Groceries · Planned, not paid, ≈ €45.00".
- Decision on the open edge: a list that mixes planned and recorded rows (search results) has no list to put a caption above, so its planned rows keep "Planned, not paid" (`upRow(u, { mixed: true })`). A renewal row keeps "Renews", and a calendar row before today keeps "Handled", because those words say something the caption does not. DESIGN.md section 5 records both.
- Renders (`.local-output/apply-decisions/`, ignored): `t2-planning-en.png`, `t2-overview-ru.png`, `t2-cal-ru.png`. The caption sits flush with the rows; the render audit reports no finding.

## 2.1 iPad account page (decision 11, IP-02)

- Red: `AccountSplitTests` (new) failed first: there was no `.acct-l` or `.acct-r`, and `PushedPageTests` still expected one 720 pt column for the account page on all four profiles.
- Green: `python3 -m unittest -q test_root_mockup_audit_oct14_ip.AccountSplitTests test_root_mockup_audit_oct14_ip.PushedPageTests`: 6 tests pass (the module has 130 s of Chrome runs in the full file, and passes). `AccountSplitTests` measures the two columns on ipad11l and ipad13l in EN and RU at L and xxL: side by side, records at least 380 pt (456 pt at xxL), the history column at least 300 pt, a 24 pt gap, the chart at scale 0.95 to 1.06 (so `ipdChartWOr()` gives its width), one point for each day, three rows, no label outside the chart, no horizontal overflow. A second test checks that ipad11p, ipad13p, and the Split View window keep one column, and a third that the latest balance row equals `recFmt(recBalanceAt(...))` and that hidden mode draws no line, no row, and no value.
- Renders (`.local-output/apply-decisions/`): `t3-11l-en-L.png` (light, EN, L), `t3-11l-ru-xxL.png` (RU, xxL), `t3-13l-en-xxL-dark.png` (dark, xxL). The render audit reports no finding. At xxL the record rows move the amount under the name, as every xxL row does.
- Judgment: the account page has no balance series in the fixture, so the history is derived with `recBalanceAt()` for each day (the formula of the hero). The history appears only in the split layout, because the decision adds a trailing column and no narrower layout asked for it. DESIGN.md section 11 says so.

## 3.1 Card height when amounts are hidden (decision 9, CC-20)

- Red: the new `test_the_card_animates_its_height_when_hiding_amounts_shortens_it_and_changes_at_once_in_reduced_motion` failed first (no height animation), and `test_hide_is_at_once_show_fades_over_the_short_duration_and_a_hide_stops_a_show` and `test_the_full_design_md_table_stays_as_text` named the old contract.
- Fix finding: a first version animated `height` of a content-box card and the border box measured 138 pt too tall (the card padding); `.mo-card` sets `box-sizing:border-box`, and the test reads the keyframes (start at the old height, end at the new height) and the final height.
- Green: `test_root_mockup_signature.SoftContinuityMotionTests` (34 tests, 326 s) and `test_design_index_motion` pass. The new test checks 350 ms, the shared settle curve (the numbers of `--mo-ease`, not the selection curve), start and end heights for hide and show, no clip left after the animation, and no animation with `motion=reduced`.
- Measured: Overview 802 pt to 556 pt (default size) and 1002 pt to 705 pt (xxL); Planning 707 pt to 655 pt.
- DESIGN.md: section 4 (hidden variant), section 10 (a Card height row, mirrored word for word in the design index motion table; the table test now expects 15 rows), and section 15 (the open decision row is removed).

## 3.2 Row menu height (decision 10, OT-21)

- Red: `test_the_shared_menu_row_is_the_native_42_pt_row` (renamed from the 44 pt test) and `MenuAndSheetTests.test_more_menu_matches_the_native_menu` of `test_mockup_device_chrome` were changed to 42 pt first, and failed against `min-height:44px`.
- Green after `min-height:42px` on `.menu button`: `test_root_mockup_audit_oct14_ot` and `test_mockup_device_chrome` pass. The OT-21 note in the handoff and the docstring of the probe test now say 42 pt and name the owner decision.
- DESIGN.md: section 4 (Customize) states that the row menu is the native Menu and that iOS sets the row height, and section 11 lists the rows of a native menu as the exception to the 44 pt touch target.
- The render audit `small-target` report on the 42 pt rows is accepted as native, as the decision says. No audit script rule was added: the finding stays visible in a render and this note names it.

## 4.1 Tracked service tile reads Added (decision 8, WC-09)

- Checked `widgets.html`: it has no service catalog, picker, or add tile (`rg` for catalog, picker, gallery, Added, tracked finds only the card catalog comments), so nothing needs a fix there. The behavior of the decision already exists in `upcoming-calendar.html`: `test_wc09_add_picker_does_not_suggest_tracked_services` (11 tests of `test_calendar_audit_oct14` pass) checks that every brand tile of the Add subscription picker reads "Added", opens the tracked subscription (`data-sub`), starts no draft (`data-add` is absent), and that no candidate is a tracked service.
- Judgment: the brief asked for section 16 (Widgets). A widget never adds a subscription, so a catalog rule there would describe nothing that exists. The rule is in DESIGN.md section 5 beside the Upcoming agenda, with a link to the calendar mockup. The decision log and the widgets handoff say so.

## 5.1 DESIGN.md sentence length (DM-24, partial)

- Counter (a scratch script, not committed; the same rules for the start and the end): split the prose at a full stop, an exclamation mark, or a question mark that is followed by a capital letter, a quote, or xxL; do not split at a colon or a semicolon; skip tables, headings, and code; count a list item apart; strip the list dash and the bold label (Owner decision, Design default) before counting words; count a sentence of more than 25 words. Start of the round (main at 15e8f8c1): 71. End: 0. With the bold label counted as words, the same counter gives 76 at the start and 0 at the end. The counter of round 1 gave 67 at its end; its rules differ in the splitting, so the numbers are not comparable.
- Seven commits, by section: sections 1 to 3 (71 to 63), section 4 (to 47), sections 5 and 6 (to 29), sections 7 to 9 (to 16), sections 10 to 16 (to 0), and the owner decision sentences that only a label-counting counter finds (76 to 0 on that counter). Each sentence was split at a clause break or reworded without changing the rule; owner decision words are unchanged, except that a quoted example now follows the word Example.
- Section 9 was done. `test_design_md_colors` compares only the section 9 tables with `docs/design/color-tokens.json`, never its prose, so the prose could change; the test passes after every commit, and `color_tokens.py --check --gate` exits 0 and `token-matrix.py --gate` gives 0 failures for the root mockup and the calendar.
- A rewrap touched only the lines that a sentence spans, so a few lines are short. No Markdown link was split across lines (checked with a regular expression over the file).
- `test_design_md_colors`, `test_design_index*`, and `test_skill_integrity` pass after each commit.

## 6.1 Final checks

- `python3 tools/run-python-tests.py` once: 2709 tests, 170 workers, 3 failed workers. The failures were Chrome exits (status 2) under the load of three other lanes and two timing tests: `test_mockup_device_chrome.StatusBarTests`, `test_mockup_glass_review.GlassStateTests`, `test_mockup_design_audit_p2_catalogs.ColorTokenTests`, and `test_chrome_cleanup_failures` (three tests that depend on denying a process-group kill). Rerun alone, every one of them passes (9 tests of the first and third together, the glass module, the cleanup module).
- `git diff --check` is clean for every commit. `./tools/openspec.sh validate apply-design-decisions-2026-10-15 --strict` passes.
- Unrun: VoiceOver, a device or Simulator, native rendering, and the native Menu row height (the probe value of 42 pt comes from the owner brief and the earlier probe).
