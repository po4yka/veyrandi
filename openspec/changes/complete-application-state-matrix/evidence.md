# Evidence

Implementation is in progress. Native UI remains deferred. Actual state checks will be recorded per slice; no planned result is acceptance evidence.

## 1. No transactions

Existing behavior was already implemented; TDD production red is not applicable. `mise exec -- python3 -m unittest discover -s tools/tests -p test_matrix_no_transactions.py -v`: 2 tests passed. The initial broader Add assertion was corrected to the approved Capital Add account route; it was a test-scope error, not a behavior red.

## 3. Unsupported/stale statistics

Existing statistical behavior was already implemented; production TDD red is not applicable. `mise exec -- python3 -m unittest discover -s tools/tests -p test_matrix_statistics.py -v`: 2 tests passed after correcting the test to select the Saved fact filter and the existing timed-out copy.

## 5. Offline

Existing behavior was already implemented; production TDD red is not applicable. `mise exec -- python3 -m unittest discover -s tools/tests -p test_matrix_offline.py -v`: 1 mixed-command integration test passed. Accepted expense and complete transfer group are verified separately; transfers are not stored as duplicate expense rows.

## 6. Permission denied

Existing behavior was already implemented; production TDD red is not applicable. `mise exec -- python3 -m unittest discover -s tools/tests -p test_matrix_permissions.py -v`: 1 cross-permission/current-role test passed. EUR 992.00 remains unchanged throughout the location command.

## 9. Shared access changed

Existing behavior was already implemented; production TDD red is not applicable. `mise exec -- python3 -m unittest discover -s tools/tests -p test_matrix_access.py -v`: 1 queued shared-access integration test passed, with zero remote receipts while denied and one after current authority resumes.

## 8. Save/apply failure

Existing behavior was already implemented; production TDD red is not applicable. `mise exec -- python3 -m unittest discover -s tools/tests -p test_matrix_failure.py -v`: 1 cross-owner failure/resume test passed. Failed save leaves EUR 1,000.00; independent EUR 2.00 and resumed EUR 8.00 leave EUR 990.00, two records, one effect per operation.

## 10. Hidden/locked

Existing behavior was already implemented; production TDD red is not applicable. `mise exec -- python3 -m unittest discover -s tools/tests -p test_matrix_privacy.py -v`: 2 tests passed, including EN/RU variants. Reviewed against DESIGN.md sections 5 and 12: hiding values does not require hiding every record name. EUR 936.73 and the stored EUR 63.27 expense remain unchanged.

## 7. Uncertain/duplicate capture

Worker TDD observed missing duplicate warning, default source-overlap acceptance, lost correction destination, incorrect positive-source debit and half-pair tombstone; minimal fixes passed. Parent `mise exec -- python3 -m unittest discover -s tools/tests -p test_matrix_duplicate_capture.py -v`: 10 tests passed. Worker affected legacy suites: 66 transfer/connection tests and final 30 duplicate/connection tests passed. Browser EN L/light and RU xxL/dark show the review and save controls with zero dialog horizontal overflow; screenshot inspections are in `.local-output/state-matrix-renders/`. Palette unchanged; taste A–C review found no new composition/copy issue. Source fingerprint warnings never auto-merge distinct approved payments.

## 11. Empty context

Worker expected reds covered missing catalogue recovery/challenge copy and undersized unstyled recovery controls. Parent `mise exec -- python3 -m unittest discover -s tools/tests -p test_matrix_empty_context.py -v`: 6 tests passed. Worker legacy connector/purchase/life sweep: 69 tests passed. Browser EN L/light and RU xxL/dark have zero horizontal overflow, >=44pt normal filters and 52pt large filters/recovery rows; screenshot `.local-output/state-matrix-renders/matrix-empty-fixed-ru-xxL.png` inspected. Brokerage/Balances and recovery copy are translated. Taste A–C review found no new clipping/target/copy defect after the layout correction.

## 2. Missing comparison inputs

Worker TDD observed missing basis routes, invalid-hours crash, incomplete dated-currency disclosure and dead observation field. Parent `mise exec -- python3 -m unittest discover -s tools/tests -p test_matrix_comparison.py -v`: 15 tests passed; 12 existing confirmed-defect tests also passed in the worker. Exact examples: EUR 200 / 10 hours gives EUR 20/hour and 80 hours for EUR 1,600; EUR 160 plus USD 160 at 0.92 gives EUR 307.20 for 16 paid hours. Snapshot restore remaps job/cost/override identities and restores no authority. Parent browser EN L/light and RU xxL/dark setup has zero horizontal overflow and >=52pt review controls; `.local-output/state-matrix-renders/matrix-comparison-ru-xxL.png` inspected. Observation start appears only for shifts; hidden setup conceals values. Mobbin/60fps are unavailable; existing approved form/list components guide Preserve mode. Taste A–C review found no remaining layout/copy defect.

## 12. Cancelled task

Worker public reds covered lost dirty connector/import input, half-retained paused review, actual lock loss, hidden owner cleanup, rollback/shape failures and new-store deletion leaks. Parent final runs: 23 cancellation tests, 16 comparison tests and 20 chart tests passed. Worker affected sweep passed 115 collected cases plus its separately added precommit-account case. Complete snapshots include pending import review and acceptance markers; restore remaps scoped identities and rolls back imports and comparison choices together. Local deletion clears only its book and retains other books/backups. Parent observed a blank required comparison date accepted into an unrestorable choice; `.local-output/state-matrix-comparison-date-red.log` records the expected red, and the current 16-test comparison run verifies retained draft instead. EN L/light and RU xxL/dark discard review has zero horizontal overflow and 54pt large-text actions; screenshot `.local-output/state-matrix-renders/matrix-cancel-ru-xxL.png` inspected. Native component mapping remains Form/List/sheet/confirmationDialog; first native TDD is partial10/remaining14 import, actual lock, restart and original receipt recovery. No composition/copy finding after scoped recovery review.

## 4. Too little chart data

Worker TDD observed omitted one-point history, bridged missing observations, fabricated Overview changes, false complete subscription totals, known-zero share wording and date-label collision. Parent `mise exec -- python3 -m unittest discover -s tools/tests -p test_matrix_sparse_charts.py -v`: 20 tests passed. Worker existing targeted42 and final Capital8 tests passed, plus handler hygiene10. Headless geometry covers EN L/RU xxL in All/3M, exact endpoint dates retained and no axis collisions. Parent partial RU xxL browser inspection confirms split segments, zero horizontal overflow, no NaN/Infinity and no axis overlap; `.local-output/state-matrix-renders/matrix-capital-fixed-ru-xxL.png` inspected. Native mapping is the existing Swift Charts/List boundary; first native slice is zero/one/two/missing-middle snapshots and original-currency forecast recovery. The worker handoff owner/case mapping is mirrored by named test classes; examples EUR 12 plus EUR 12 refund = zero net expense, EUR 120 known plus USD 240 at 0.92 = EUR 340.80 complete only after conversion. Full repository gate is pending below.

## Comparison scope and source-name followup

Public event red (`.local-output/state-matrix-comparison-scope-red.log`) confirmed a silent Viewer setup action and translated user source name. The setup now explains read-only access and opens the existing read-only job list without a draft or mutation. Dynamic accepted-cost labels preserve the user name; fixed option labels remain localized. The two new tests passed; the complete comparison module passed 18 tests before the final literal-name fixture refinement, and that final two-test subset also passed.

The first full gate ran 2,367 Python tests and found three regressions: the old unscoped import receipt assertion, the old nine-scenario count, and an internal unglued caption separator. The caption now supplies hours and period as separate structured parts. Caption suite7, QFX identity1 and scenario/reset8 tests passed. The review scenario reset test covers all five added sparse controls and still requires no app-layer review controls and exact original data restoration. Full-gate rerun follows after this stable followup.
