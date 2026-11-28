## 1. Lane selection

- [x] 1.1 Make `tools/test-ios.sh` refuse a missing lane, a lane without filters, a bare target, and `--full` with filters, before the Simulator check; add `--full <lane>` for a complete lane in any argument position.
  - Evidence (2026-11-28): `mise exec -- python3 -m unittest tools.tests.test_test_lanes tools.tests.test_xcode_workers` ran 46 tests, OK. Under `/bin/bash` 3.2.57, no lane, `ui`, `ipad`, `ui VeyrandiUITests`, `ui --full VeyrandiUITests/X`, and `nope` each exit 2 before the Simulator check; `--full ui` reaches the `VEYRANDI_SIMULATOR_ID` check.

## 2. Guides and agents

- [x] 2.1 Change `AGENTS.md`, `README.md`, `docs/testing.md`, `docs/ci.md`, the `ios-build-test` and `ios-visionkit` skills, the `simulator-runner` and `ci-triager` agents, and the `record-snapshots.sh` message to targeted commands first and `--full` on request.
  - Evidence (2026-11-28): `python3 tools/verify-skills.py` exit 0; `mise exec -- python3 -m unittest tools.tests.test_agent_hooks tools.tests.test_skill_integrity tools.tests.test_skill_trigger_eval` OK; `git diff --check` clean.

## 3. Final check

- [x] 3.1 Validate this change strictly and run `./tools/check-specs.sh`.
  - Evidence (2026-11-28): `./tools/openspec.sh validate require-targeted-test-runs --strict --no-interactive` and `./tools/check-specs.sh` exit 0.
