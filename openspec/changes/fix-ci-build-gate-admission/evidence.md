# Evidence

- Original hosted failure: Apple CI run [39010006117](https://github.com/po4yka/veyrandi/actions/runs/39010006117), commit `92ae6e27f62f3ca765bb4ddc007e26c73804fb34`. Both source and finalization reject admission before work. Workflow calls the installed gate at `~/.local/bin/build-gate`; the log does not distinguish a missing held marker from invalid slot metadata.
- Specification: `./tools/openspec.sh validate fix-ci-build-gate-admission --strict --no-interactive` passed before the implementation edit.
- Red: `python3 -m unittest tools.tests.test_ci_ios.AdmittedPhaseTests.test_public_phase_accepts_held_marker_without_slot_and_preserves_child_status tools.tests.test_ci_ios.AdmittedPhaseTests.test_public_phase_rejects_invalid_held_marker_before_child_launch` ran 2 tests; marker-only admission failed for all three phases with the original gate error. All invalid-marker cases prevented the child side effect. Log: `.local-output/build-gate-fix/red.log`.
- The controlled short-process regressions test CLI transport only. They do not claim real compiler admission or native acceptance.
- Green: `python3 -m unittest tools.tests.test_ci_ios tools.tests.test_ci_phase_budgets tools.tests.test_ci_phone_preflight` passed all 69 tests in 164.515 seconds. Log: `.local-output/build-gate-fix/focused.log`.
- `mise exec -- actionlint` and `mise exec -- zizmor --offline --no-progress --strict-collection --collect workflows actions dependabot -- .github` passed. `git diff --check` passed.
- First `CARGO_BUILD_JOBS=4 CMAKE_BUILD_PARALLEL_LEVEL=4 build-gate -- mise exec -- ./tools/check.sh` attempt passed specs, workflow checks and secret scanning, then stopped because the fresh worktree had no pinned mockup-browser cache. No source test failure was reported. Install the existing pinned runtime before retrying; no browser substitution is allowed.
- Genuine machine-gate smoke, complete repository check and hosted confirmation are pending.
