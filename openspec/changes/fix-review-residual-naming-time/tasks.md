# Tasks

## 1. F590 Canonical time zone identifiers

- [x] 1.1 Add tests for the scenarios in the financial-values delta (schedule clock and captured event with EST, PST and IST rejected; America/New_York, America/Los_Angeles and UTC accepted) and observe them fail.
- [x] 1.2 Add `DomainTimeZone`, use it in `IntegrationValidation`, `ScheduleClock`, `ClockResolver` and `CapturedLocalEvent`, and observe the tests pass.

## 2. F718 Priority direction

- [x] 2.1 Add a test that `BudgetRule` exposes `rank` and no `priority`, and that `FundingDefinition` exposes `priority`, and observe it fail.
- [x] 2.2 Rename `BudgetRule.priority` to `rank` at every call site, fix the stale doc comments and the planning docs, and observe the tests pass.

## 3. F94 Liquid funding predicates

- [x] 3.1 TDD is not applicable to a behavior-preserving removal: `Account.init` already rejects the cases. Run the existing account invariant, card payment, funding use, funding backing and cash retention tests first and record that they pass.
- [x] 3.2 Remove the redundant type predicates from `CardPaymentEvidence`, `FundingUseResolution`, `FundingBackingState` and `CashRetentionEngine`, and run the same tests again.

## 4. F23 Stable entity tags

- [x] 4.1 Add `stableTag` to `DomainEntity` with a temporary reflecting default, add the order test with two entity types whose tags sort opposite to their names, and observe it fail.
- [x] 4.2 Make `EntityPointer` keep `stableTag` instead of `typeName`, order by it, and observe the test pass.
- [x] 4.3 Add the scan test for tag equals type name and unique tags, remove the default, add `stableTag` to every conforming type, and observe the build and all tests pass. (The scan test passes only after the mechanical edit, so it is red before it.)

## 5. Verification

- [x] 5.1 Full `swift test -Xswiftc -warnings-as-errors` passes.
- [x] 5.2 `./tools/lint.sh` passes.
- [x] 5.3 `./tools/openspec.sh validate fix-review-residual-naming-time --strict --no-interactive` passes. `./tools/check-specs.sh` passes 31 of 32 items; the one failure is the archived fix-review-reporting-ui-app change (2 incomplete tasks), which this branch does not touch and which fails the same way on origin/main.
- [x] 5.4 The working tree is clean.
