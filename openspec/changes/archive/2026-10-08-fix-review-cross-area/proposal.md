# Proposal

## Why

The area fixes of the code review are integrated, and two cross-area items remain. Finding F822 shows that `./tools/check.sh` and CI run `swift test` without code coverage, so a new financial branch with no test lowers coverage and nothing reports it. The reporting-ui-app area could not delete `Tests/VeyrandiCoreTests/AppIdentityTests.swift` (F821) because a permission check blocked the command; the integration must confirm the end state.

## What Changes

- Collect code coverage in the package test step of `./tools/check.sh` with `swift test --enable-code-coverage`. A new script, `tools/verify-coverage.py`, reads the SwiftPM coverage JSON, sums line coverage over the files under `Sources/`, and fails when the percentage is below the floor in `config/coverage-floor.json`. The floor is the value measured on the integrated tree, rounded down, so the gate fails only on a real drop. (F822)
- CI runs `./tools/check.sh`, so it gets the same gate with no change to a workflow file.
- Confirm that F821 is complete: the tautological `AppIdentityTests.swift` file is absent, no reference remains, and `tools/tests/test_app_identity.py` is the replacement check. No source change is needed. (F821)
- Close task 35.7 of the archived `fix-review-analytics` change as not applicable. It asks for a rewrite of a branch that is now published on `main`, and a history rewrite of published history is not allowed.

No production Swift behavior changes, so there are no new Swift tests. The coverage script has Python unit tests written first.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `test-validation`: ADDED requirement for a code coverage floor in the local package test gate.

## Impact

`tools/check.sh`, the new `tools/verify-coverage.py` and `config/coverage-floor.json`, a new `tools/tests/test_verify_coverage.py`, and `docs/testing.md`. The archived `fix-review-analytics` task list changes for task 35.7. No production dependency, no workflow file and no migration path.

Not changed here, and recorded as open in the final report: the Simulator run of task 30.5 and the `feat/summary-card` merge of task 30.6 in `fix-review-reporting-ui-app`. Both need a Simulator or another contributor's branch.
