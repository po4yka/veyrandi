# Evidence

Production TDD is not applicable to this offline artifact. Node VM tests exercise templates and events. Layout did not change; no render was needed. Native checks are unrun.

## Space privacy (Family with records, Home)

- Reproduction on the base file (`05e045f2`): in Family and Home, `analytics` shows "Personal facts", "Reviews to answer", "Purchase patterns", and the "Laptop plan, Incomplete, Choose a comparison basis" card. With amounts hidden, the Analytics of Family also shows the insights, "Subscriptions a year", "September story", "Purchase reviews", and "Purchase patterns". Overview, Transactions, Planning, and Capital of both spaces held no Personal data in either mode.
- Red then green: `tools/tests/test_root_mockup_space_privacy.py` (4 tests). Against the base file (`MOCKUP_PATH`), `test_a_non_personal_space_shows_no_personal_data_on_any_root_screen` failed for Family and Home in EN and RU (4 subtests, all on `analytics`, shown and hidden); against the fix all 4 tests pass.
- Tests: the scan test builds the Personal ids and names from the fixture (`D.ledger`, `D.accounts`, `D.investments`, `D.debts`, `D.subs`, `D.upcoming`, `OCC.seeds`, `plnList()`), removes what the space owns, and checks the text and every `data-action` of every root screen (`Object.keys(SCREENS)`) with amounts shown and hidden, plus the entry points `sa-hub`, `pd-reviews`, `pd-patterns`, `insight-page:laptop`, `wb-open` and the four copy strings in EN and RU. `test_family_keeps_its_own_records_and_reports` (Shared top-up, Cash flow, Categories), `test_personal_after_setup_keeps_the_personal_entry_points`, and `test_personal_with_records_still_offers_its_own_entry_points` keep the Personal space whole.
- Decision: the gate is `ST.space === 'personal'`, not `stOwn()`. With `stOwn()` the statistics, comparison, and cancellation matrix tests (Personal after setup) lost their entries: the first full run failed 27 tests of `test_statistical_fact_workflows` and others in `test_matrix_statistics`, `test_matrix_comparison`, `test_matrix_cancellation`, `test_automation_workflows`, `test_purchase_decision_workflows`, and `test_root_mockup_audit_oct14_as`. The space gate fixed all of them except the three listed under "Tests updated".

## Tests updated

- `test_matrix_comparison` (`test_viewer_setup_explains_access_and_keeps_read_only_source_route`, `test_snapshot_restore_remaps_selected_job_cost_and_override_without_source_access`) and `test_matrix_cancellation` (`test_book_deletion_clears_its_pending_import_and_comparison_without_other_book_or_backup_loss`) opened the comparison page from the Laptop plan card in a shared or restored space. That card is Personal now. They open the page with `ACTION_HANDLERS['insight-page']('laptop')`, so they still test the comparison inputs, the viewer read-only state, and the restore. The page route of a shared space has no entry point on a root screen; that is a hand-off (see the report).

## Declined

None.

## Checks

- `python3 tools/run-python-tests.py` (2880 tests): the only failures were the three tests above, which the run read before they were updated. Run alone after the update: `test_matrix_cancellation`, `test_matrix_comparison`, and `test_root_mockup_space_privacy` (45 tests) pass.
- `git diff --check` is clean. `./tools/openspec.sh validate fix-design-audit-space-privacy --strict` is valid.
