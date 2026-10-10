# Evidence

TDD applies to the verifier (group 2). The export wiring in `tools/check.sh` (group 3) has no unit boundary; the module check makes it self-checking, and the check used is stated per row. Logs are in `.local-output/`.

## Root cause

| check | command | result |
| --- | --- | --- |
| test bundles | `ls .build/debug` after `swift test --enable-code-coverage -Xswiftc -warnings-as-errors -v` (Swift 6.4, swiftlang-6.4.0.34.1, Swift Build backend) | 6 bundles, one for each test target; 6 XCTest and 6 Swift Testing `.profraw` files merged into `default.profdata`; tests pass, exit 0 (`swift-test-coverage-verbose.log`) |
| SwiftPM report | per-bundle `xcrun llvm-cov export -summary-only` of each bundle, compared with `codecov/Veyrandi.json` | `Veyrandi.json` is identical to the export of `VeyrandiApplicationTests` (270 files, same line summaries); the other 5 exports differ. Only modules `VeyrandiApplication` and `VeyrandiCore` |
| SwiftPM source | `SwiftTestCommand.processCodeCoverage` before swiftlang/swift-package-manager@62c2f8d457 | exports once for each test product to the same JSON path; the last product wins. The upstream commit (2026-08-31) exports all binaries in one call; the selected toolchain does not include it |

## Verifier (group 2)

| test | command | red | green |
| --- | --- | --- | --- |
| `test_a_report_without_a_module_of_the_repository_fails_and_names_it` | `python3 -m unittest tools.tests.test_verify_coverage -v` | 1 failure: `AssertionError: 0 == 0`; the verifier accepted a report with one module of 4 (`coverage-red.log`) | 8 tests OK (`coverage-green.log`) |
| existing 7 tests on a temporary `Sources/` tree; `test_files_outside_the_sources_directory_do_not_count` adds a dependency checkout path | same | not observed separately: the fixture paths changed from `/r/Sources/...` to real paths under `--sources` in the same step as the prefix filter | pass |
| `test_a_directory_without_swift_files_is_not_a_module`, `test_report_paths_through_a_symbolic_link_count` (from the review) | same | 2 failures: `no file from these modules under Sources: Leftover` and `no executable lines under Sources` (`coverage-red-2.log`) | 10 tests OK (`coverage-green-2.log`) |

## Report from every bundle and floor (group 3)

| check | command | result |
| --- | --- | --- |
| old report against the new verifier | `python3 tools/verify-coverage.py .build/debug/codecov/Veyrandi.json` | fails: `the report has no file from these modules under Sources: VeyrandiIntegrations, VeyrandiUI` |
| all-bundle report | `xcrun llvm-cov export -summary-only -instr-profile=default.profdata -object <each of 6 bundles>` | all 4 modules: Application 306/315 (97.14%), Core 18090/18758 (96.44%), Integrations 1265/1314 (96.27%), UI 1386/2298 (60.31%); total 21047/22685 = 92.7794% |
| previous scope on the same run | same sums over `Veyrandi.json` | 18396/19073 = 96.4505%; Core and Application values are unchanged in the full report |
| floor | `config/coverage-floor.json` | 96.45 → 92.77 (measured 92.7794%, truncated to two decimals). Not a relaxation: the old floor described 19073 lines in 2 modules; the new floor describes 22685 lines in 4 modules. Raise it when UI tests are added |

## Repository check (group 4)

| check | command | result |
| --- | --- | --- |
| repository gate on the final tree | `./tools/check.sh` | exit 0 (`check-coverage-modules-final.log`): specs 44 and 45 items pass; actionlint pass; zizmor no findings; gitleaks no leaks; 1007 tooling tests OK; project, skills, privacy manifest and lint pass; package tests in 6 bundles pass (1693, 180, 91, 54, 41 and 9 tests); `Production line coverage 92.78% meets the floor 92.77%` |
| earlier gate attempts | same | not counted: one stopped by a full disk (`OSError 28`), one by an external SIGTERM during the tooling tests, one stopped by hand to apply review fixes. A standalone tooling run on a host with load average near 1000 had one headless Chrome timeout in `test_tiles_fit_and_meet_the_hit_area_in_a_browser`; that test passed alone and in the final gate |
| specification and whitespace | `./tools/openspec.sh validate measure-all-coverage-modules --strict --no-interactive`; `git diff --check` | valid; clean |

## Scenario coverage

| scenario | evidence |
| --- | --- |
| Coverage at or above the floor | `test_coverage_at_the_floor_passes_and_prints_both_values`; all-bundle report passes |
| Coverage drops below the floor | `test_coverage_below_the_floor_fails_and_names_both_values`; all-bundle report against the old floor 96.45 failed with 92.78% |
| Test files are excluded | `test_files_outside_the_sources_directory_do_not_count` |
| Unusable report | `test_a_report_without_sources_fails`, `test_invalid_json_fails`, `test_a_missing_report_fails` |
| Module missing from the report | `test_a_report_without_a_module_of_the_repository_fails_and_names_it`; the SwiftPM report fails and names `VeyrandiIntegrations, VeyrandiUI` |
| Package tests run as several test binaries | the all-bundle report has files from all 4 modules of 6 bundles; `./tools/check.sh` below |

## Review

An independent review found no critical or high issue. Applied: the codecov path is assigned before `dirname`, so a failed `swift test --show-codecov-path` stops the script; report paths are resolved; only directories with Swift files are modules; the module test also checks that the measured module is not named; design and task wording match the observed checks; `docs/testing.md` states how a scope fix records a new floor. Not applied: a `nullglob` guard for the bundle glob, because the unexpanded glob already fails the step with the missing path.
