# Evidence

Scope: five confirmed HTML mockup defects from the 2026-10-12 UI coverage audit. Native UI is excluded. Validation results will be recorded after each observed check.

Public regression boundaries: existing mockup record/edit/search/profile actions and rendered views, Capital displayed hit regions, and catalog scope text. Goal wording is documentation-only; production TDD does not apply.


## A01: wage equivalents

- Red: `python3 -m unittest discover -s tools/tests -p 'test_mockup_confirmed_defects.py'`: salary correction still showed 80 hours, expected 40.
- Green: `PYTHONPATH=tools/tests python3 -m unittest test_mockup_confirmed_defects.WageEquivalentTests`: 2 passed. Corrected/fractional/missing/nonpositive and hidden states covered. Missing fixture navigation and the existing Incomplete label were corrected in the test setup; those setup failures are not behavior red evidence.

## A02: profile replacement

- Red: `PYTHONPATH=tools/tests python3 -m unittest test_mockup_confirmed_defects.ProfileReplacementTests`: cancellation lost the masked original profile. An earlier multi-step probe could not continue because the profile had already disappeared; the bounded cancellation assertion supplies the red evidence.
- Green: cancellation regression passed after the sheet-local replacement change. Rejection/confirmation/hidden regression added at the same event boundary; final class result recorded below.


## A02 final regression

`PYTHONPATH=tools/tests python3 -m unittest test_mockup_confirmed_defects.ProfileReplacementTests`: 2 passed, including rejection, confirmation and suffix hiding. The mock DOM does not recompute ancestor text after a child status update, so the regression reads the actual status element.

## A03: ledger search

- `PYTHONPATH=tools/tests python3 -m unittest test_mockup_confirmed_defects.LedgerSearchTests`: observed red for missing saved-field results, then green; observed red for original USD lookup after correcting transfer/filter test setup, then green; observed red for retained August lookup, then green.
- Source fields: note, tag, payee and current category. Amounts: symbol/code original lookup, transfer and EUR Amount filter, hidden matching, unchanged actual totals. Historical scope: August filter, matching note, excluded September record, preserved ordinary outside-month history section.
- `PYTHONPATH=tools/tests python3 -m unittest test_root_mockup_records.RecordsSearchFilterTests test_mockup_confirmed_defects.LedgerSearchTests`: 17 passed. Initial day-period changes broke two existing assertions; the implementation now retains the established September context while historical filters use their selected period. Assertions were not loosened.

## A04: Capital targets

- Red: `PYTHONPATH=tools/tests python3 -m unittest test_mockup_confirmed_defects.CapitalTargetTests`: range target measured 43.6875 points, below 44; history points also had the reported scaled radius.
- Green: same command, 2 passed. Compact/large/iPad and EN-normal/RU-larger target dimensions pass; compact larger-text point centers resolve to their own action.

## A05: goal scope

`PYTHONPATH=tools/tests python3 -m unittest test_mockup_confirmed_defects.GoalScopeTests`: catalog handoff scope regression failed on stale exclusion wording, then passed after the wording correction. The initial probe did not run renderNotes; it was test setup, not red behavior evidence. Production TDD is not applicable to this documentation correction.


## Additional search boundaries and integration

- `PYTHONPATH=tools/tests python3 -m unittest test_mockup_confirmed_defects`: 11 passed. Added KWD three-decimal and JPY whole-unit queries and current-space source isolation. Fresh/shared positive search chrome remains deferred; the isolation case checks its query projection rather than claiming a usable shared search flow.
- Browser: source freshness was checked after full reload (hash-only navigation had reused the pre-fix script). Twelve screenshots cover wage card/detail, profile draft/cancel, historical note search, and Capital at compact EN/light/normal and iPad RU/dark/larger text. Settled captures wait for finite animations; historical/Capital captures additionally verify no dialog or ghost remains. Original profile suffix and route remain after cancellation in both environments.
- Initial screenshot attempts caught transition ghosts; they were replaced by settled captures and do not supply final visual acceptance.
- Existing `RecordsSearchFilterTests`, `FactCardTests`, and Capital module: 29 cases were run; the two temporary period regressions were repaired. The search class plus new search cases then passed (17 tests). The complete repository gate will provide final integration evidence.


### Locale precision boundary

`PYTHONPATH=tools/tests python3 -m unittest test_mockup_confirmed_defects.LedgerSearchTests.test_russian_decimal_comma_respects_original_currency_precision` failed with no KWD result for 12,345. Query grouping now preserves a single Russian decimal comma; the same regression passes. Final focused module now has 12 cases.


### Approved sentence vocabulary

Final review found that a percentage in the insight summary sentence would conflict with DESIGN.md section 4. The specification and regression were revised to the accepted pay-multiple count: 0.25 of pay (equivalent to 25 percent) rather than a percentage sentence. The revised wage regression failed on the percentage wording, then passed with the count-based sentence. No owner design decision changed.


## Final checks

- `build-gate -- mise exec -- ./tools/check.sh`: exit 0. 1918 Python tests in 120 worker batches, zero failures/import errors; specification/security/action/lint checks; generated project, 44 skills and privacy manifest; Swift package build/tests; production line coverage 93.13 percent (21178/22740), above 93.08 percent. Log: `.local-output/confirmed-check.log`. The gate initially queued behind unrelated machine builds; no slot or resource limit was bypassed.
- The final wage copy keeps the approved pay-multiple count rather than a percentage sentence. Its revised public-boundary regressions passed, and the full Python gate also passed afterward. Final EN/RU wage renders were inspected.
- `./tools/openspec.sh validate fix-confirmed-mockup-defects --strict --no-interactive`: passed; final validation is repeated with completed tasks.
- `git diff --check` and audit artifact local-link/ID checks: passed. No native, manifest, dependency, migration or provider files changed. Ignored browser output was preserved under `.local-output/`.
- Native Simulator interaction, VoiceOver, physical devices, real provider validation, persistence and publication remain unrun and outside the authorized mockup-only scope.


## Delivery review

The staged diff contains 13 intended mockup, handoff, test, audit and specification files, with no native paths. Staged whitespace review found and corrected one extra EOF blank line in the new delta. New artifact whitespace, all 200 unique feature IDs and local links pass. The Capital test name now states target resolution rather than claiming a physical snapshot-opening test; its unchanged two geometry cases passed after that naming/import-order correction. The full repository gate includes 2150 Swift tests across seven bundles in addition to the 1918 Python tests.

All implementation/validation tasks are complete. Git delivery is the authorized next action; the final response will report the observed commit SHA and status. No push is requested.
