# Tasks

## 1. Root cause

- [x] 1.1 Run `swift test --enable-code-coverage -v`, export each test bundle alone, and compare the exports with `codecov/Veyrandi.json`. Check: the SwiftPM report is identical to the export of one bundle, and the SwiftPM source shows one export for each bundle to the same JSON path. (`-v` does not print the `llvm-cov` calls.)

## 2. Verifier fails on a missing module

- [x] 2.1 Add `test_a_report_without_a_module_of_the_repository_fails_and_names_it` to `tools/tests/test_verify_coverage.py` and observe it fail because the verifier accepts the report.
- [x] 2.2 Count only files under the resolved `Sources/` directory and fail with the names of modules that have no file in the report. Check: `python3 -m unittest tools.tests.test_verify_coverage` passes.

- [x] 2.3 Add `test_a_directory_without_swift_files_is_not_a_module` and `test_report_paths_through_a_symbolic_link_count`, observe both fail, then resolve report paths and count only directories with Swift files as modules. Check: the verifier tests pass.

## 3. Report from every test bundle

- [x] 3.1 Export the merged profile against every `*.xctest` bundle in `tools/check.sh`. Check: the old single-bundle report fails the new verifier, and the new report names all four modules.
- [x] 3.2 Measure the coverage over all modules, record it in `config/coverage-floor.json` truncated to two decimals, and describe the module check in `docs/testing.md`. Check: the floor is not above the measured value.

## 4. Verification

- [x] 4.1 `./tools/check.sh` passes, and strict OpenSpec validation and `git diff --check` pass. Record the results in `evidence.md`.
