# Evidence

## Measurement before the change

- Runs 48586691952 and 48516164948: a full run with the native lanes took 218.6 and 233.6 minutes. The native group started after `prepare` (146.8 and 142.1 minutes: about 122 minutes of iOS analysis part 1, then 23.4 and 18.3 minutes of signing and discovery). `prepare` waited 0.1 to 35.7 minutes in the queue in runs 48586691952, 48516164948, 48470150033 and 48314050305.
- A hosted iOS part built its compiler evidence in 1038 to 1075 seconds and analyzed 825 files in 5357 to 6255 seconds (4 processes).
- On a 14-core Mac, one `VeyrandiUI` analyzer process peaked at 2.9 to 3.2 GB; four processes analyzed 32 files in 140 seconds and one process in 199 seconds.
- Changed Swift files between consecutive 01:37 UTC `main` heads from 2026-12-01 to 2026-12-11: 55 to 238 on most days, 996 and 1277 on two refactor days.

## Local checks of the change

| Command | Result |
| --- | --- |
| `mise exec -- python3 tools/run-python-tests.py` | exit 0, 614 tests |
| `actionlint .github/workflows/ci.yml` | exit 0 |
| `zizmor --offline --no-progress --strict-collection --collect workflows actions dependabot -- .github` | exit 0, no findings |
| `npm run spec:check` | exit 0 |
| `./tools/openspec.sh validate shorten-full-ci-run --strict --no-interactive` | valid |
| `./tools/openspec.sh validate gate-main-merges --strict --no-interactive` | valid |
| `shellcheck tools/analyze.sh`, `ruff check` on the changed Python files | exit 0 |
| Base lookup of `tools/ci-analysis-plan.py` against the real run history (read-only API) | base `06c87cf96` (run 48586691952); the changed `tools/analyze.sh` selects all files |

## Scenarios

| Scenario | Coverage |
| --- | --- |
| Weekday night after a passed analysis | `test_ci_analysis_plan.py` (base selection, iOS count, parts), `test_analysis_scope.py` (combined arguments) |
| No passed analysis or a changed analysis input | `test_ci_analysis_plan.py` |
| A newer full run failed its iOS analysis | `test_ci_analysis_plan.py` |
| Sunday and manual runs | `test_ci_analysis_plan.py`, `test_ci_ios.py` (cron lines) |
| Native lanes run in parallel | `test_ci_ios.py` workflow contract (no `needs`, own discovery, finalizer input) |
| Fresh signed products | `test_ci_hosted_inputs.py` |
| Phase bounds | `test_ci_phase_budgets.py`, `test_ci_ios.py` phase table |

## Review

An independent static review found two important defects: stale living requirements, and a weekday base that skipped a newer failed analysis. Both are fixed: the change modifies "Validation lanes run in bounded time" and "Independent CI evidence", and a newer failed iOS analysis selects all files. The nits are also fixed: the iOS part count excludes `#if os(macOS)` files, the search reads 100 runs within 90 seconds, and the documents no longer say that Release and the Mac analysis share one runner.

## Gaps

- No hosted run shows that the fresh signed build, Simulator start and enumeration fit the 75-minute phase; before, the group build alone had 75 minutes.
- Tasks 3.1 and 3.2 need hosted runs: a manual full run after the merge and the next weekday scheduled run. The owner starts the manual run.
