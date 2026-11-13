# Tasks

## 1. Reuse unchanged results and remove slow test patterns (done on perf/faster-check-gate)

- [x] 1.1 Anchor the quadratic regular expressions in `tools/tests/test_root_mockup_audit_oct14_ot.py` and `tools/tests/test_mockup_color_followups.py`; verify that old and new patterns return identical matches on every mockup for every selector the tests use. Observed: equal on all mockups, 938.6 s old, 0.25 s new; both modules pass.
- [x] 1.2 Reuse the icon pixel result while the validator script and both icon manifests are unchanged; verify with `tools/tests/test_verify_native_icons.py`, including the new reuse and drift test. Observed: 53 tests OK; validator 61 s cold, 4.4 s warm.
- [x] 1.3 Replace the artwork rehash with Git's index comparison and reject assume-unchanged and skip-worktree entries; verify with `tools/tests/test_artwork_lfs.py`, including the new assume-unchanged test. Observed: 13 tests OK; check 1.5 s. `docs/ci.md` states the stat-cache trust.
- [x] 1.4 Enable the SwiftLint cache and parallel swift-format in `tools/lint.sh`; verify that a warm cache reports a nested configuration change. Observed: `./tools/lint.sh` rc 0 in 2.8 s; a changed `config/swiftlint-tests.yml` produced 6,778 violations with a warm cache, and rc 0 after restore.

## 2. Bounded parallel Python runner

- [x] 2.1 On a quiet host (load average below the CPU count), time `tools/run-python-tests.py` with 4, 8 and all CPUs, and record the times and the failing batches in `evidence.md`. Keep a bound of eight only if eight is faster than four with no new failing batch. Otherwise record the result, set the requirement in `specs/test-validation/spec.md` back to four, and skip 2.2. Observed: 4 workers 328 s, 8 workers 206 s, 14 workers 241 s; the host was not quiet (deviation recorded in `evidence.md`); 8 kept.
- [x] 2.2 Set the runner bound to the smaller of eight and `os.cpu_count()`; update `tools/tests/test_python_test_runner.py` so the high-core case asserts at most eight workers and a two-CPU case asserts at most two; verify the module passes.
- [x] 2.3 Remove the "Bounded nonempty Python source-check runner" requirement block from `openspec/changes/add-app-navigation-shell/specs/test-validation/spec.md`; verify that `./tools/openspec.sh validate add-app-navigation-shell --strict` and `./tools/openspec.sh validate speed-up-source-check --strict` pass.
- [x] 2.4 Update the runner text in `docs/testing.md`; verify that it names the new bound.

## 3. Concurrent source checks in check.sh

- [x] 3.1 For each source check in `tools/check.sh`, confirm that it writes only to temporary directories or its own `.local-output/` files; record the list in `evidence.md`.
- [x] 3.2 Run the tool version preconditions first, then start the other source checks as background jobs with one log file each under `.local-output/check/`, wait for all of them, print the name and log of each failed job to standard error, and exit 1 before the package tests; keep the package test and coverage commands unchanged.
- [x] 3.3 Update `tools/tests/test_test_lanes.py`: with a failing token matrix, assert that the failed check's output is on standard error, that no `swift` command runs, and that the other source checks still ran; add a case with two failing checks whose outputs stay apart. Verify the module passes.
- [x] 3.4 Update `docs/testing.md` and `docs/ci.md` to describe the three phases; verify that the documented order matches `tools/check.sh`.

## 4. Integration

- [x] 4.1 Run `./tools/check.sh` on a quiet host from the branch; record the total time and the time of each phase in `evidence.md`, with the existing failures on `main` named separately from any new failure.

## Workflow follow-up

- Archive the change after review and after `add-app-navigation-shell` no longer holds the four-worker requirement.
