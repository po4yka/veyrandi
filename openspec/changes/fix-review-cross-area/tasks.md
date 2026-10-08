# Tasks

## 1. Integration build fix

- [x] 1.1 TDD is not applicable to a compile repair; the checks are `swift build --build-tests -Xswiftc -warnings-as-errors` and the full test run in group 4. Make `AssetPositionInput.capturedRecords` throwing and add `try` at its call sites and in `CapitalArithmetic` and `CostBasisEngine`, because `FinancialInputCapture.record` throws since the foundation fix.

## 2. Unused imports

- [x] 2.1 TDD is not applicable to import cleanup; the check is `./tools/analyze.sh`. Remove the 17 imports that `swiftlint analyze` (`unused_import`) reported after the area fixes.

## 3. F822 Code coverage floor

- [x] 3.1 Add `tools/tests/test_verify_coverage.py` for the scenarios in the spec delta and observe it fail because the script does not exist.
- [x] 3.2 Add `tools/verify-coverage.py` and a placeholder `config/coverage-floor.json`. Check: the Python tests pass.
- [x] 3.3 Measure the production line coverage with `swift test --enable-code-coverage -Xswiftc -warnings-as-errors` and record it in `config/coverage-floor.json` rounded down to one decimal.
- [x] 3.4 Run the package tests with coverage and the verifier from `tools/check.sh`, and describe the floor in `docs/testing.md`. TDD is not applicable to the wiring; the check is the observed verifier output.

## 4. F821 and archived task closure

- [x] 4.1 Confirm F821: `Tests/VeyrandiCoreTests/AppIdentityTests.swift` is absent, `rg AppIdentityTests` finds no source or project reference, and `tools/tests/test_app_identity.py` passes. TDD is not applicable to a confirmation.
- [x] 4.2 Close task 35.7 of `fix-review-analytics` as not applicable: the branch was merged and pushed, and a history rewrite of published history is not allowed.

## 5. Verification

- [x] 5.1 `swift test --enable-code-coverage -Xswiftc -warnings-as-errors` passes and `python3 tools/verify-coverage.py` accepts the report.
- [x] 5.2 `./tools/lint.sh` passes.
- [x] 5.3 `./tools/check-specs.sh` passes for this change. The one failing item, `fix-review-reporting-ui-app`, has tasks 30.5 and 30.6 open by design and is listed in evidence.md.
- [x] 5.4 `./tools/analyze.sh` passes.
- [x] 5.5 `./tools/build.sh` passes.
- [x] 5.6 `python3 -m unittest discover -s tools/tests` and `python3 tools/verify-project.py` pass.
