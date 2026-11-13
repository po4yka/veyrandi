# Evidence

## Observed hosted failure

Apple CI run 39466786639, job 118781020274, passed the source and Release commands on 46adb913. The always-run failure collector then read the older tests-ui-0-ec6db252-9bcb-4726-aa77-4743e9dd3302.xcresult and failed because its Info.plist was absent. Preparation was skipped; the final missing-current-products failure was a consequence. The original log is retained in .local-output/remediation-46adb913-ci-failure.log.

## Public TDD

Planning passed `./tools/openspec.sh validate fix-ci-current-attempt-diagnostics --strict --no-interactive` before behavior changed.

RED: `mise exec -- python3 -m unittest tools.tests.test_export_test_diagnostics.CurrentAttemptDiagnosticTests.test_source_job_does_not_read_an_older_corrupt_native_bundle` ran one test in 0.708s. The unchanged collector queried the old bundle and returned 1 after controlled SDK exit 64, with the missing-Info.plist message. This was a behavior failure, not a CLI or import failure.

The same public test passed after current-job selection was implemented (one test, 0.082s). The diagnostic module then passed all 11 tests in 3.326s, including a current interrupted receipt, exact PNG/TXT identity, foreign ownership and paths, and an unreadable current result despite a cached Passed summary.

The first combined module run executed 84 tests in 64.633s with one cancellation-fixture error: its temporary path used the macOS /var symlink, which the new path ownership guard rejected before child readiness. The test now uses the canonical temporary directory, retaining its original cancellation and process-isolation assertions.

GREEN: `mise exec -- python3 -m unittest tools.tests.test_ci_ios tools.tests.test_export_test_diagnostics` passed all 84 tests in 54.504s. This includes the original cancellation, command status, deadline and isolation cases, and the new producer check that the exact result is registered before native interruption and remains in the final receipt with status 143 after owned cleanup. Python syntax parsing, strict OpenSpec validation and `git diff --check` also passed.

`mise exec -- actionlint` and the existing offline strict zizmor command passed. No full current-source check, hosted green, app build or native acceptance is claimed here. Existing full-upload globs and bounded ordinary log copies remain unchanged and can contain historical context; they do not prove current native acceptance.

## Combined Main repository check

On the Main working tree based on 46adb913, after this diagnostic fix and the separately reviewed Budget-only integration, `build-gate -- mise exec -- ./tools/check.sh` completed with exit 0. All 3,156 Python tests passed in 198 workers, with no failed workers or import errors. All Swift package runs passed; production line coverage was 94.05% (39,215/41,695), above the unchanged 94.02% floor. Strict validation passed for 153 active and 112 archived OpenSpec items. Project verification, formatting, lint, color, workflow security and secret checks passed. Log: `.local-output/remediation-budget-diagnostics-main-check/check.log`. This proves the local source boundary; current-head hosted CI and native execution remain separate, unfinished checks.
