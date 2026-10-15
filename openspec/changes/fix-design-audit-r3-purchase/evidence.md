# Evidence

Production TDD is not applicable to this offline artifact. Node VM tests exercise templates and events, and independent Decimal calculations check source amounts. Browser layout renders use the audit harness. Native acceptance is not claimed.

## Seeded record kind (coordinator item)

- Red: `python3 -m unittest discover -s tools/tests -p test_root_mockup_audit_r3_purchase.py`: `SeededRecordKindTests` failed (kind undefined).
- Fix: `deriveFixture` sets `kind` on every seeded record. Green: the same command, 2 tests OK.

## Purchase decisions (R3B-03, R3B-04, R3B-08, R3B-10, R3B-11, R3B-12, R3B-18)

- Red then green: `python3 -m unittest tools.tests.test_root_mockup_audit_r3_purchase`. `OptionAndComparisonTests` failed first on the missing "≈", the unsigned resale row, the renamed rows, the direction sentence, the inline titles, the Skip outcome state, and the hub heading, then passed.
- Independent Decimal checks in the tests: 1,600.00 − 600.00 = 1,000.00 (Kalia Book 14), 1,900.00 − 700.00 = 1,200.00 (Kalia Book 16), difference 200.00; at a net 20.00 an hour, 1,000.00 and 1,200.00 are 50 and 60 hours.
- Updated tests: `test_plan_workflows` (RU comparison: the sentence ends in a typed name), `test_purchase_decision_workflows` ("Not spent" without "estimate").
- Reopen is offered only when no funds moved to a goal and the outcome is not Buy. A Bought plan offers no action, because its linked record owns the outcome.
- Decision (R3B-12): Outcomes shows decided plans only, so the hub never counts a waiting plan twice.

## Jobs and voice (R3B-05, R3B-06, R3B-07, R3B-15, R3B-19)

- Independent checks: 25.00 an hour × 0.8 = 20.00 net; (7.5 + 6 + 8.25) h × 25.00 = 543.75 gross, 435.00 net; 1,600.00 ÷ 20.00 = 80 hours; 2,180.00 + 400.00 = 2,580.00 and 400.00 − 435.00 = −35.00 for the receipt review.
- `JobTests` and `VoicePathTests` in the same module. Updated tests: `test_root_mockup_audit_oct15_r2f` (job detail labels, signed deductions, no Still to receive before a receipt, shift hours) and `test_root_mockup_records` (the Voice path sentence).
- R3B-06 decision: the basis and qualifier are a footer line because a value row cannot hold a sentence. The stored estimate keeps `calc` (price, hourly net rate, currency), so the footer follows the app language.
- R3B-10 for jobs: `backTarget` resolves a back target with an argument; `test_job_back_button_names_the_job_list`. Suites run after the change: `test_root_mockup_audit_oct14_as`, `test_matrix_cancellation`, `test_root_mockup_audit_oct14_pc`, `test_root_mockup_audit_oct15_r2f`, `test_purchase_decision_workflows`, `test_plan_workflows`, `test_root_mockup_records -k oice`: all OK.

## Renders

`.local-output/fix-r3-purchase/` (ignored by the repository), harness `render.sh` with `frame=1&motion=reduced`: `opt-en`, `opt-ru-xxl`, `cmp-en-xxl-dark`, `cmp-ru`, `plan-wait-en`, `plan-skip-en`, `skip-review-en`, `plan-skip-ru-xxl-dark`, `hub-en`, `records-small-en`, `job-en-xxl`, `job-ru-xxl-dark`, `receipt-review-en-xxl`, `hours-review-ru`, `hours-done-en-xxl-dark`. The render audit reported no finding in any of them. Inspected by eye: option, comparison (EN xxL dark, RU), Skip plan (EN, RU xxL dark), records, job (RU xxL dark), receipt review, hours review (RU), hours result (EN xxL dark). Defects found in the renders and fixed: the Russian "Decision" heading, the job back button naming the tab, and the comparison footer without an equivalent row.
