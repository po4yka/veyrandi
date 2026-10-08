# Evidence

TDD applies to the coverage verifier (group 2). The compile repair, the wiring and the confirmations have no new Swift behavior, so TDD is not applicable to them; the check used is stated per row.

| item | test or check | command | red | green |
| --- | --- | --- | --- | --- |
| F822 | tools/tests/test_verify_coverage.py (7 tests: at the floor, below the floor, test files excluded, no Sources, invalid JSON, missing report, tracked floor valid) | python3 -m unittest tools.tests.test_verify_coverage | script absent: 6 failures and 1 error | 7 tests OK |
| F822 | measured floor | swift test --enable-code-coverage -Xswiftc -warnings-as-errors, then python3 tools/verify-coverage.py "$(swift test --show-codecov-path)" | n/a | 1634 tests in 262 suites passed; production line coverage 96.32 percent (18119 of 18811 lines); floor 96.3 |
| compile repair | n/a (compile repair, TDD not applicable) | swift test --enable-code-coverage -Xswiftc -warnings-as-errors | build failed on the merged tree: 9 "call can throw, but it is not marked with try" errors in AssetPositionSideInputs, CapitalArithmetic and CostBasisEngine | build and tests pass |
| unused imports | n/a (import cleanup, TDD not applicable) | ./tools/analyze.sh | 17 unused_import violations in 17 files (16 test files and Currency.swift) | 0 violations in 577 files; unsigned test build passed |
| F821 | n/a (confirmation) | rg AppIdentityTests (outside openspec); python3 -m unittest tools.tests.test_app_identity | n/a | no Swift reference; the 4 Python identity tests pass; the Swift file is absent from the tree |
| 35.7 | n/a (task closure) | git merge-base --is-ancestor 5289b85 origin/main | n/a | succeeds: the analytics branch is published on main |

## Final gate

All commands ran in the review-integration worktree on the final tree before archive.

| command | result |
| --- | --- |
| swift test --enable-code-coverage -Xswiftc -warnings-as-errors | pass: 1634 tests in 262 suites, plus 178, 84 and 9 tests in the other targets; no failures |
| python3 tools/verify-coverage.py "$(swift test --show-codecov-path)" | pass: 96.33 percent against floor 96.30 |
| ./tools/lint.sh | pass, exit 0 |
| ./tools/check-specs.sh | 30 of 31 items pass before archive; the failing item is the archived fix-review-reporting-ui-app (tasks 30.5 and 30.6 open) |
| ./tools/analyze.sh | pass: 0 violations in 577 files |
| ./tools/build.sh | pass: unsigned Simulator build |
| python3 -m unittest discover -s tools/tests | pass: 184 tests |
| python3 tools/verify-project.py | pass after xcodegen generate |

Not run: Simulator UI, e2e and snapshot lanes (`./tools/test-ios.sh`), `./tools/check.sh` as one command (its steps ran separately; actionlint, zizmor and gitleaks were not run).

## Items that remain open

- fix-review-reporting-ui-app 30.5: Simulator run of the launch, lifecycle and snapshot lanes for F625 and F638. It needs a Simulator that no other contributor uses.
- fix-review-reporting-ui-app 30.6: merge conflicts with `feat/summary-card`. That branch is another contributor's work; resolve it at that merge.
