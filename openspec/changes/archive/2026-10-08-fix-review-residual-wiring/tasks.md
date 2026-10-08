# Tasks

Each behavior item has a failing-test task, then a fix task. Record real red and green results in evidence.md. All commands run in the `residual-wiring` worktree.

## 1. Account binding uniqueness

- [x] 1.1 Add tests in `Tests/VeyrandiCoreTests/Integration/EvidenceMatchingBindingTests.swift`: two active bindings for one identity fail with `duplicateIdentity`; an archived duplicate passes and the bindings are captured; a foreign-space binding fails with `scopeMismatch`; a repeated binding ID fails. Observe red.
- [x] 1.2 Add `accountBindings` to `EvidenceMatchingRecords`, validate and capture it in `EvidenceMatchingEngine`. Check: focused test suite.

## 2. Deposit input capture

- [x] 2.1 Add tests in `Tests/VeyrandiCoreTests/Capital/DepositCaptureTests.swift`: captured inputs differ for opening date, rate, day count, cash flow date, cash flow amount, close-early flag and early fee. Observe red.
- [x] 2.2 Add `DepositInputCapture` and use it in `DepositEngine.evaluate`. Check: focused suite and `DepositCalculationTests`.

## 3. Deposit received interest

- [x] 3.1 Add tests in `DepositScenarioTests.swift`: engine evaluation with a valid link keeps the amounts; a link dated after maturity or before opening fails with `outOfRange("deposit received interest date")`; a principal, a trashed and a missing link fail through the engine. Update the direct validator test to the new signature. Observe red.
- [x] 3.2 Add `events` to `DepositCalculationInput`, add the date range to `validateReceivedInterest` and call it in `DepositEngine.evaluate`. Check: focused suite.

## 4. F84 side events

- [x] 4.1 Add a test in `LedgerTransferTests.swift`: a trashed source or destination event fails `requireSideEvents` with `invalidState("bilateral side event")`. Observe red.
- [x] 4.2 Reject a side event without financial effect. Record in `docs/domain-model.md` that the paired command must call the check. Check: focused suite.

## 5. F236 balanced coverage

- [x] 5.1 Change `aBalancedMixedSignComponentCannotBackPaidCoverage` to the new rule and add tests in `FinancialEngineReadContractTests.swift`: balanced `debtPrincipal` card repayment backs a payable and not a receivable; balanced receipt (cash in, credit account out) backs a receivable and not a payable; balanced `transferPrincipal` bank to card backs a payable; an own-account transfer still fails; an unbalanced mixed component still fails. Observe red.
- [x] 5.2 Evaluate direction on movements outside credit accounts for balanced principal components. Update `docs/financial-engines.md`. Check: focused suites and `ForecastTransferCoverageTests`.

## 6. F345 estimate revisions

- [x] 6.1 Add tests in `Tests/VeyrandiCoreTests/Planning/Remaining/PlanCostRevisionTests.swift` for each scenario of the requirement, including tie-breaks, a unit-priced component, a foreign space, a missing component and captured inputs. Observe red.
- [x] 6.2 Add `revisions` to `PlanCostInput`, resolve the effective revision, add the expired gap and the capture. Update `docs/remaining-financial-calculations.md`. Check: focused suites for plan cost.

## 7. F332 carry gap text

- [x] 7.1 Update `BudgetRolloverTests.swift` to the source-naming text and add the chain test with two different gap texts. Observe red.
- [x] 7.2 Track `carrySource` in `BudgetEngineState.swift`. Update the docs line. Check: focused suite.

## 8. F826 debt payoff gap arrays

- [x] 8.1 Tighten the `contains` check in `DebtPayoffCalculationTests.swift` to an exact array. Check: focused suite. TDD note: tests only, no red expected.

## 9. F784 remaining tests

- [x] 9.1 Add a same-revision `RecurrenceTerms` calendar test in the new `ObligationCalendarSameRevisionTests.swift`. Check: focused suite.
- [x] 9.2 Add a bounded two-year daily-compounding deposit test in `DepositScenarioTests.swift` or a new file. Check: focused suite.
- [x] 9.3 Confirm that the multi-trash command is covered by `multipleRemovalOperations`; record in evidence.md.

## 10. Finish

- [x] 10.1 Run the full `swift test`, `./tools/lint.sh`, `./tools/check-specs.sh` and strict OpenSpec validation. Leave a clean tree.
