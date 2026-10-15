# Evidence

Production TDD is not applicable: the artifact is an offline HTML mockup. Red-green evidence comes from template tests and Chrome geometry checks; renders go to the ignored `.local-output/fix-r2-followups/`.

## 1. AX3 and AX5 overflow (task 1.1)

- Red: `python3 -m unittest test_root_mockup_audit_r2_followups` (in `tools/tests`) failed in 14 of 40 cases before the change: the summary amounts (`.sent .v`), the Cash flow facts, the ring tile text (`.b` of the row amounts and `.tile-left`), the long words «Обязательства» and «Запланированные», and chevrons of 32.2 pt, at AX5 in EN and RU and at AX3 in Capital.
- Green: the same test passes for the 5 screens, AX3 and AX5, EN and RU, large and compact (40 cases): no text or control reaches past the right edge of the scroll area, the scroll area does not scroll sideways, and every period chevron is 44 by 44 pt or more.
- Renders `.local-output/fix-r2-followups/ov2.png` and `ov3.png` (Overview, RU, compact, AX5): the sentence amounts and the Cash flow facts fit the line; the Week tile text wraps.
- Decision: the fit is a shrink-to-fit pass (one unit, down to the Body size) after a layout step that gives the figure the whole line (own line for each Cash flow fact and for the ring tile text). DESIGN.md section 2 says a figure never truncates or wraps and shrinks to 0.7, then keeps shrinking on a lead or a detail; section 11 says a figure that does not fit moves to its own line.

## 2. Sheet titles (task 2.1)

- Red: `test_root_mockup_audit_r2_followups.SheetTitleTests` failed in all 12 cases (xxL, AX3, AX5; EN and RU; large and compact) because the title had `hyphens: auto` and `overflow-wrap: break-word`.
- Green: after `hyphens:none`, `overflow-wrap:normal`, and the title fit in `fitTitles()`: no word broken, the title fits its line, and the size is at least 0.7 of the size before the fit.
- Render `.local-output/fix-r2-followups/sheet-ru.png` (Add sheet, RU, compact, AX5, `motion=reduced`): «Добавить» on one line, no render-audit finding.

## 3. Life and capital forms (task 3.1)

- Red: `test_root_mockup_audit_r2_followups.LifeFormBuilderTests` (4 tests) failed before the change: the nine life and capital forms drew `label[for]` over the field (`.rec-field`), the goal form had no More options group, and the work-time comparison inputs used `.rec-form`.
- Green: the 4 tests pass. Every form (goal, debt, position, asset, job, business, list, habit, owned item) shows one `.fcell` row per field with its native menu or date picker in the value column and no seconds; the goal form puts the name, target, and currency first, and the date, linked account, image, recurring contribution, and minimum reserve under More options; a goal action form (contribute) is a grouped row; the comparison inputs and the reference hours of a chosen job are grouped rows.
- Existing modules after the change: `test_capital_life_workflows`, `test_root_mockup_audit_oct14_pc`, `test_purchase_decision_workflows` (their field ids and `type()` calls are unchanged), `test_plan_workflows`, `test_matrix_*`, `test_root_mockup_taste_planning`, `test_root_mockup_records`, `test_upcoming_mockup_tracking`, `test_root_mockup_sub_viz`: 550 and 102 tests pass. No test needed an update.
- `test_root_mockup_audit_oct15_r2f.test_opening_balance_preview_names_the_account` fails on the base commit `e54bf7c5` as well (the RU text expects "€8,800.00" and the Node ICU gives the RU grouping); it is not caused by this change.
- Renders `.local-output/fix-r2-followups/goal-form.png` (EN) and `debt-form-ru.png` (RU, xxL, compact). The render audit reports one `word-break` on the label «Сумма основного долга» at xxL in RU: the label rule of AS-7 (`.grp .cell .k` hyphenates) applies to every grouped form, the purchase forms included; it is not changed here.
- Decision: the optional ids are declared per field list (`lfOptionalIds`) from the plan functions: an id is optional when its plan accepts an empty value or has a default. A field that the plan requires (for example the asset valuation source) stays in the first group.

## 4. Screen names (task 4.1)

- Red: `test_root_mockup_audit_r2_followups.ScreenNameTests` (2 tests) failed before the edit: F-267 and F-268 named "System handoffs", F-265 named "per-space wait tiers", `docs/purchase-decisions/screen.md` named "Wait tiers editor", and the artifact kept three unused Russian copy keys of the old names.
- Green: both tests pass. Searched `docs/`, the handoff, and the artifact for `System handoffs`, `Wait tiers`, and `Check basis` (case-insensitive): the remaining hits are the sentence of the handoff that records the rename ("System handoffs is now Shortcuts and Wallet"), DESIGN-independent domain wording ("wait tier" for one threshold in `docs/features/**` and `calculation-rules.md`), and archived OpenSpec changes, which are history.
- Declined: renaming the domain word "tier" in `docs/features/**` and `docs/purchase-decisions/calculation-rules.md`. It names a threshold, not a screen.

## 5. Close (task 5.1)

- `python3 tools/run-python-tests.py`: 2801 tests in 176 workers, 9 failed workers. Chrome exit status 2 and timeouts under load caused 10 errors in `test_mockup_design_audit_p2`, `test_mockup_design_audit_p2_calendar`, `test_mockup_design_audit_r2_system`, `test_mockup_glass_review`, and `test_root_mockup_audit_oct14_ip`; the modules together (132 tests) pass on a rerun.
- Two failures are not caused by this change and fail the same way on the base commit `e54bf7c5` (checked with `MOCKUP_PATH`): `test_root_mockup_audit_oct15_r2f.test_opening_balance_preview_names_the_account` (RU number format in Node) and `test_root_mockup_signature.SoftContinuityMotionTests.test_the_tab_lens_slides_on_the_selection_curve_and_the_screen_swaps_at_once` (the selected tab symbol class `sf sf-heavy` of R2S-10 is not in the allowed list `tab-lens`, `sf` of the test). Hand-off to their lanes.
- The whitespace check of the commits is clean and `./tools/openspec.sh validate fix-design-audit-r2-followups --strict` is valid.
