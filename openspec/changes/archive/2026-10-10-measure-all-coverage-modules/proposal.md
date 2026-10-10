# Proposal

## Why

The coverage floor in `./tools/check.sh` measures only part of the production code. On 2026-10-09 the report that the gate reads contained files from `Sources/VeyrandiCore` and `Sources/VeyrandiApplication` only. No file from `Sources/VeyrandiUI` or `Sources/VeyrandiIntegrations` was measured, although test targets exercise both modules. The gate passed with a value that did not describe the code under `Sources/`.

## What Changes

- `./tools/check.sh` builds the coverage report from the merged profile and every test bundle of the package, not from the single-bundle report that SwiftPM writes.
- `tools/verify-coverage.py` counts only files under the package `Sources/` directory and fails when a module directory under `Sources/` has no file in the report. The message names each missing module.
- `config/coverage-floor.json` records the value measured over all modules on this tree. The value is 92.77, lower than the previous 96.45, because UI and integration code now counts. Coverage of the modules that the old report measured does not change.
- `docs/testing.md` states that the floor covers every module.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `test-validation`: the requirement "Code coverage floor in the package test gate" also requires a report from every test binary and a failure for a module without measured files.

## Impact

`tools/check.sh`, `tools/verify-coverage.py`, `tools/tests/test_verify_coverage.py`, `config/coverage-floor.json`, and `docs/testing.md`. No production Swift code, dependency, schema, or CI workflow changes. CI runs `./tools/check.sh`, so CI gets the same gate.

## Acceptance

The verifier regression test fails before the fix and passes after it. `./tools/check.sh` passes, and the coverage step reports a value over all four modules that is equal to or above the recorded floor.
