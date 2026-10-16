# Evidence

Production TDD is not applicable to this offline artifact. Node VM tests exercise templates and events (`tools/tests/mockup_runtime.cjs`). Native checks are unrun.

## Space-owned work-time comparison and purchase decisions

- Red then green: `tools/tests/test_root_mockup_space_decisions.py` (12 tests) against the base file (`22683236`) failed before any change to the mockup: no `insight-page:worktime` or `pd-hub` in Planning of Family and Home (EN, RU, shown and hidden), `wbStore().cost` was `fixture` (expected `none`), the comparison page and its inputs sheet were not reachable (`missing insight-page:worktime`, `missing wb-setup`), the Viewer test found no entry, and the fixture-cost test read 1600 outside Personal. After the change all 12 pass.
- Tests: both entries in Planning and the purchase routes in Analytics for Family and Home in EN and RU, amounts shown and hidden; no doubled entry when the space has a plan; Personal keeps `insight-page:laptop`, `pd-reviews`, and its Planning without the work-time row; no Personal name, id, Laptop plan, or 1,600 figure on `insight:worktime`, `pd-hub`, `pd-waiting`, `pd-reviews`, `pd-patterns`, `pd-rules`, `pd-challenges`, and `pd-system` (EN, RU, shown and hidden); no default cost without an own plan ("Choose a cost"), then `plan:<id>` with the own plan (250 EUR at 160 EUR per 8 hours gives 12.5 work hours, never 1,600), the cost list holding no `fixture`; one "Uses your own jobs and pay" line on the page and one in the sheet (EN, RU); a Viewer opens the existing read-only sheet and no draft; a stored `fixture` cost outside Personal is unavailable; Personal keeps `fixture` and 1,600; review counts follow the space (Family 1 with Housing as a review category and `PD.now` set past the due date, Home 0, Personal its own) and the hub, reviews page, and Waiting list show the own data only.
- Updated tests: `test_root_mockup_space_privacy.py` no longer forbids `pd-reviews`, `pd-patterns`, "Reviews to answer", and "Purchase patterns" outside Personal (they are space-owned now); `insight-page:laptop`, `wb-open`, `sa-hub`, "Laptop plan", and "Personal facts" stay forbidden. `test_matrix_comparison` (Viewer in a shared space) opens the page through the Planning entry (the hand-off of the 2026-10-15 change is closed).
- Defect found on the new page: the basis rows of the insight page were bare cells without label and value spacing ("Дата сравнения24 сент. 2026 г."); they are a grouped list now.
- Renders (`.local-output/fix-space-decisions/`, `motion=reduced`, EN and RU, size L and xxL, light and dark): `fam-plan-*` (Planning of Family, empty), `fam-plan2-*` (with a plan, scrolled), `home-plan-*`, `fam-an-*` and `home-an-*` (Analytics, scrolled), `fam-wt-*` (the comparison page), `fam-sheet-*` (the inputs sheet), `fam-hub-*` (Purchase decisions). The render audit reported only `truncated` on the inline toolbar title in RU (`b "Планирование"`, `b "Сравнение с рабочим временем"`), which the base file reports too (`base-fam-plan-ru`); no `small-target`, `bad-value`, or `word-break`. RU select values in the inputs sheet at xxL are cut by the native control width (existing behavior of the sheet).

## Declined

None.

## Checks

- `python3 tools/run-python-tests.py` (2892 tests, 181 workers): 0 failed workers, 0 import errors.
- `git diff --check` is clean. `./tools/openspec.sh validate add-space-owned-decision-entries --strict` is valid.
