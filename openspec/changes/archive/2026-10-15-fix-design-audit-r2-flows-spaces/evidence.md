# Evidence

Production TDD is not applicable to this offline artifact. Node VM tests in `tools/tests/test_root_mockup_audit_oct15_r2f.py` exercise templates and events. Layout is checked with renders from the harness under `motion=reduced`; native checks are unrun.

## R2F-01, R2F-07 (read-only spaces)

- Red then green: `python3 -m unittest tools.tests.test_root_mockup_audit_oct15_r2f` (`test_read_only_planning_has_no_cover_action`, `test_read_only_root_screens_state_the_reason`): 2 passed.
- Renders `.local-output/fix-r2f/ro-ov.png` (EN) and `ro-pl-ru-xxl.png` (RU, xxL): one status line under the space label, no render-audit findings.

## R2F-04 (trip members)

- `test_trip_member_repayment_reads_paid_back`: the owner row keeps "paid €48.03"; Anna reads "paid back €10.00 · share €24.02" (EN) and "возвращено" (RU). Red before the edit (no "paid back" text), green after.

## R2F-20, R2F-21, R2F-26 (join, members, sync conflict)

- `test_join_preview_leads_with_the_card_and_clears_the_field`, `test_viewer_members_page_hides_invitations_and_repeated_rights`, `test_sync_conflict_rows_show_the_earlier_value_and_time`: 3 passed (new). The old join test assertion on "veyrandi://join · ends studio" in `test_root_mockup_settings.py` now checks the role sentence, because the token read-out is removed by R2F-20.
- `python3 -m unittest tools.tests.test_root_mockup_settings`: 92 passed.
- Renders `.local-output/fix-r2f/join-prev.png`, `join-prev-ru-xxl.png`, `viewer-members.png`, `sync-conflict.png`: no render-audit findings.
- The empty read-only space text no longer repeats the status line (R2F-07): it says "Ask the owner for edit access."
- No shared-space fixture with records was added: none of the owned findings needs it (the Viewer members page renders on the Home space with a role change in the test).

## R2F-02, R2F-03, R2F-23 (jobs), R2F-08, R2F-09 (forms), R2F-11, R2F-22 (purchase decisions)

- New tests in `test_root_mockup_audit_oct15_r2f.py` (11 passed): `test_job_detail_separates_gross_net_and_receipts` (Decimal expectation: 21.75 paid hours at 25.00 gives gross 543.75, net 435.00, deductions 108.75), `test_shift_form_follows_the_pay_basis_in_grouped_rows`, `test_purchase_forms_are_grouped_and_ask_only_what_applies`, `test_compare_options_needs_two_options`, `test_purchase_plan_page_and_hub`.
- Existing modules after the fixture rows and form changes: `test_*workflows.py` 228 passed (includes purchase decisions, capital and life), `test_root_mockup_p1.py` 551 passed, `test_root_mockup_settings.py` 92 passed.
- Renders in `.local-output/fix-r2f/`: `job-detail.png`, `job-detail-ru.png`, `job-shift-form.png`, `job-shift-dark.png`, `pd-check.png`, `pd-check-ru-xxl.png`, `pd-decide.png`, `px-cmp.png`, `pd-hub.png`, `pd-plan.png`. The render audit reports no finding on these states except `truncated` on the title "Планирование" of the screen behind the RU xxL sheet (not part of this lane).
- Fixture rows added: job `lf-studio` and options and a wait on plan `ps-1` (see the handoff section of 2026-10-15). All 228 workflow tests still pass with them.
- Declined: none. R2F-08 covers the purchase and job forms only; the other life forms keep the plain builder (hand-off).

## R2F-13 (opening balance preview, hand-off from the import lane)

- `recOpenPreview` now reads "{Account} balance after saving: {to} (now {from})" (RU "Баланс счёта «{account}» после сохранения: {to} (сейчас {from})"). `test_opening_balance_preview_names_the_account` (new) and the opening balance tests of `test_root_mockup_records.py` (5 passed) use the new wording.

## R2F-27 (purchase sheets, hand-off from the import lane)

- Buy now and Decide now open at the medium detent (`recLarge` excludes the buy and decide modes of `pd:form`); Buy now has one explaining sentence. `test_short_purchase_sheets_are_not_large_and_buy_now_explains_itself` passed; `test_purchase_decision_workflows` 17 passed. Render `.local-output/fix-r2f/pd-buy.png`: no render-audit finding. The base has no `recFitted` helper; the lane kept the existing `recLarge` chain.
