# Tasks

Groups follow the issue order of the review file. Each behavior group has a failing-test task, then a fix task; record the real red and green results in evidence.md. All commands run in the `fix-planning-funding-forecast` worktree. A group of an uncertain finding starts with a test that pins the current behavior; its fix is a documentation change when the test passes. Group 14 changes the shared conversion helper, so do it before groups 16, 19, 20 and 26. Group 18 can break existing fixtures that trash a target or allocation but keep its records effective; fix only such fixtures and list them in evidence.md. Groups 31 to 35 share one `GoalProgress` rewrite; each adds its own piece after its test is red. Run each focused test command before and after the fix.

## 1. F360 Missing-replacement forecast gap hidden from native paths

- [x] 1.1 Add `Tests/VeyrandiCoreTests/Planning/ForecastRunBoundaryTests.swift` cases: a USD assumption with an absent replacement makes the USD path partial and leaves EUR complete; an assumption without money marks every path partial; a EUR obligation covered by a USD actual after the horizon marks both paths. Red: the USD path reports complete. Check: `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter ForecastRunBoundaryTests`.
- [x] 1.2 In `Sources/VeyrandiCore/Domain/Planning/ForecastRunCoverage.swift` match `.replacement` through the assumptions with `replacedBy` equal to the reference, and `.coveredOutsideHorizon` through the obligation due currency or the covered actual currency. Check: the same filter passes.

## 2. G-planning-funding-forecast-8 Forecast starting basis (uncertain)

- [x] 2.1 Add a `Tests/VeyrandiCoreTests/Planning/ForecastRunBoundaryTests.swift` case: a bank unit 500 USD and a credit unit -200 USD give a USD path starting at 300. The test pins current behavior, so it is expected to pass (no red); the uncertain finding is a missing rule, not a defect. Check: `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter ForecastRunBoundaryTests`.
- [x] 2.2 Add the net-position basis sentence to the Forecast run section of `docs/financial-engines.md`. TDD is not applicable to this documentation change; no code changes. Check: the same filter passes.

## 3. F373 Forecast flows from units without financial effect

- [x] 3.1 Add a `Tests/VeyrandiCoreTests/Planning/ForecastRunBoundaryTests.swift` case: a directly built read with an effective event that moves money on a trashed unit throws `missingReference`. Red: the flow enters the path. Check: `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter ForecastRunBoundaryTests`.
- [x] 3.2 In `Sources/VeyrandiCore/Domain/Planning/ForecastRunState.swift` `captureActuals`, build the `units` set from units with financial effect. Check: the same filter passes.

## 4. F380 Forecast aborts on a dispute after future coverage

- [x] 4.1 Add `Tests/VeyrandiCoreTests/Planning/ForecastRunBoundaryTests.swift` cases: a 100 EUR obligation with disputed 100 and a linked payment dated after the cutoff evaluates and adds no flow; a disputed amount in another currency still throws a currency mismatch. Red: `outOfRange` is thrown for the first case. Check: `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter ForecastRunBoundaryTests`.
- [x] 4.2 In `Sources/VeyrandiCore/Domain/Planning/ForecastRunState.swift` `captureObligations`, remove the `disputed.amount <= remaining.amount` guard and keep the currency and nonnegative checks. Check: the same filter passes.

## 5. F642 Missing entry precision

- [x] 5.1 Add `Tests/VeyrandiCoreTests/Planning/FundingTests.swift` cases for `FundingDefinition` (target, minimum reserve, fixed), `FundingAssignment`, `FundingUse`, `ForecastAssumption` and `ForecastRead` balance floor: 1000.005 USD throws precision loss, 1000.00 is accepted. Red: all five are accepted. Check: `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter FundingTests`.
- [x] 5.2 Call `requireEntryPrecision` in `Sources/VeyrandiCore/Domain/Planning/Funding.swift` (definition, assignment, use) and `Sources/VeyrandiCore/Domain/Planning/ForecastRunRead.swift` (assumption, balance floor). Run the full planning tests and correct any fixture that used a sub-minor amount; note each in evidence.md. The same call for `ObligationTerms`, `DebtDefinition`, split bills and business records is a hand-off to their areas (see design.md). Check: the same filter passes.

## 6. G-planning-funding-forecast-5 Fixed contribution currency

- [x] 6.1 Add a `Tests/VeyrandiCoreTests/Planning/FundingTests.swift` case: target 500 EUR with fixed 50 USD throws currency mismatch; fixed 50 USD with only a USD reserve is accepted; top-up without target is accepted and its plan reports "missing target amount". Red: the first case is accepted. Check: `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter FundingTests`.
- [x] 6.2 In `Sources/VeyrandiCore/Domain/Planning/Funding.swift` `FundingDefinition.init`, require the fixed currency to equal the target currency, or the reserve currency when there is no target. Check: the same filter passes.

## 7. G-x-invariants-api-16 Definition cross-field currency checks

- [x] 7.1 Covered by the test and fix of G-planning-funding-forecast-5, which is the same defect in `FundingDefinition`. Confirm the case with a mismatch between fixed and reserve currency when a target exists is in that test. The optional budget limit and statement basis checks are not done (see design.md).
- [x] 7.2 No further code change. TDD is not applicable beyond group 6.

## 8. F692 Unused allocation period

- [x] 8.1 Not reproduced: `BudgetCashFunding.swift` reads `allocation.period`, so the field is not dead; pinned by a funding run test instead. Original task: TDD is not applicable to removal of a dead field; the build and the existing card funding tests are the check. Confirm with `rg -n "\.period|period:" Sources/VeyrandiCore/Domain/Planning/Funding*.swift Sources/VeyrandiCore/Domain/Planning/CardFundingEngine.swift` that no engine reads the value.
- [x] 8.2 Skipped, field kept (see 8.1). Original task: remove `period` from `FundingAllocation` in `Sources/VeyrandiCore/Domain/Planning/Funding.swift`, the argument in `Sources/VeyrandiCore/Domain/Planning/CardFundingEngine.swift` and `Tests/VeyrandiCoreTests/FinancialCalculations/CardFundingBoundaryTests.swift`, and the `period` column in `docs/data-model.md`. Check: `swift build --build-tests` and `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter CardFundingBoundaryTests` pass.

## 9. G-planning-funding-forecast-3 Protected reserve purpose

- [x] 9.1 Add `Tests/VeyrandiCoreTests/Planning/FundingEngineBoundaryTests.swift` cases: a proposal without a protected flag for a protected-reserve target returns a protected assignment; `accept` rejects a hand-built unprotected allocation to such a target with `invalidState`. Red: the assignment is unprotected and acceptance succeeds. Check: `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter FundingEngineBoundaryTests`.
- [x] 9.2 In `Sources/VeyrandiCore/Domain/Planning/FundingProposalState.swift` set `protected` from the request or the target purpose; in `Sources/VeyrandiCore/Domain/Planning/FundingAcceptance.swift` reject a new unprotected allocation to a protected-reserve target. Check: the same filter passes.

## 10. F391 FundingAvailability duplicates engine logic

- [x] 10.1 Move the `unassigned(after:)` assertions in `Tests/VeyrandiCoreTests/Planning/FundingTests.swift` and `Tests/VeyrandiCoreTests/Planning/PlanningLifecycleTests.swift` to `FundingEngine.evaluate` with the same numbers (cash 500, allocation 300, unassigned 200; shortage with -30). Green before and after; no red because the numbers are unchanged.
- [x] 10.2 Remove `FundingAvailability.unassigned(after:)` from `Sources/VeyrandiCore/Domain/Planning/Funding.swift`. Update the `FundingAvailability` row in `docs/business-models.md` if it names the method. Check: `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter FundingTests` and `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter PlanningLifecycleTests` pass.

## 11. F370 Incomplete backing reported as shortage

- [x] 11.1 Create `Tests/VeyrandiCoreTests/Planning/FundingAcceptanceBoundaryTests.swift`: a mutation that adds an allocation in a currency without a reporting rate to a complete run throws `invalidState("incomplete funding backing")`; a real shortage still throws `outOfRange`. Red: the first case throws `outOfRange`. Check: `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter FundingAcceptanceBoundaryTests`.
- [x] 11.2 In `Sources/VeyrandiCore/Domain/Planning/FundingAcceptance.swift` throw `invalidState("incomplete funding backing")` when the candidate is incomplete and not a release without new gaps, before the backing check. Check: the same filter passes.

## 12. F382 Shortage blocks conserving reassignment (uncertain)

- [x] 12.1 Add a `Tests/VeyrandiCoreTests/Planning/FundingAcceptanceBoundaryTests.swift` case: with an account-source shortage of 50, a reassignment of 10 throws `outOfRange` and a confirmed release is accepted. The test pins current behavior, so it is expected to pass (no red). Check: `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter FundingAcceptanceBoundaryTests`.
- [x] 12.2 Add the shortage rule (only non-worsening releases and uses; no new allocation or reassignment) to the Funding section of `docs/financial-engines.md`. TDD is not applicable to this documentation change; no code changes. Check: the same filter passes.

## 13. F371 Reserve check uses retained rate

- [x] 13.1 Add `Tests/VeyrandiCoreTests/Planning/FundingAcceptanceBoundaryTests.swift` cases: an allocation with a retained estimate rate and a different read rate to the reserve currency is valued at the read rate; a retained estimate whose destination differs from the reserve currency does not throw. Red: wrong value and `currencyMismatch`. Check: `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter FundingAcceptanceBoundaryTests`.
- [x] 13.2 In `Sources/VeyrandiCore/Domain/Planning/FundingAcceptance.swift` `funded`, build the context from `run.read.records.rates` only. Check: the same filter passes.

## 14. F383 Inconsistent exchange-rate resolution

- [x] 14.1 Add `Tests/VeyrandiCoreTests/Planning/FundingEngineBoundaryTests.swift` and `Tests/VeyrandiCoreTests/Planning/ForecastRunBoundaryTests.swift` cases on one rate set: an inverse-only rate gives no conversion gap and the exact value in `evaluate`, `propose`, `accept`, forecast reporting path and `GoalProgress`; non-reciprocal same-day pair throws `conflict` at `evaluate`. Red: a conversion gap and a late conflict. Check: `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter FundingEngineBoundaryTests`.
- [x] 14.2 Change `FundingArithmetic.converted` in `Sources/VeyrandiCore/Domain/Planning/FundingArithmetic.swift` to take the cutoff and use `ExchangeSelection.select`; pass `read.cutoff` from `FundingBackingState`, `FundingProposalState`, `ForecastRunPaths`; make `ForecastRunCoverage` count an inverse rate as a conversion path. Add one sentence to the Funding section of `docs/financial-engines.md`: funding and forecast conversions use the dated direct-or-inverse selection. Check: the same filter passes.

## 15. F390 Quadratic lookups

- [x] 15.1 Add a characterization test in `Tests/VeyrandiCoreTests/Planning/FundingEngineTests.swift` with 500 accounts, units and allocations and several uses each that checks totals, outstanding values and gaps. It has no timing assertion and passes on unchanged code (no red: performance only).
- [x] 15.2 In `Sources/VeyrandiCore/Domain/Planning/FundingBackingState.swift` index accounts, units and uses by id once. Check: the characterization test and `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter FundingEngine` suites pass unchanged.

## 16. F366 Zero balance without a rate blocks the run

- [x] 16.1 Add `Tests/VeyrandiCoreTests/Planning/FundingEngineBoundaryTests.swift` and `Tests/VeyrandiCoreTests/Planning/ForecastRunBoundaryTests.swift` cases: an eligible unit with an anchored zero balance in a currency without a rate leaves the funding run complete; a forecast currency with zero start and no flows adds no conversion gap. Red: both runs are incomplete. Check: `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter FundingEngineBoundaryTests`.
- [x] 16.2 In `Sources/VeyrandiCore/Domain/Planning/FundingBackingState.swift` skip the rate lookup for a zero balance (backing amount zero); in `Sources/VeyrandiCore/Domain/Planning/ForecastRunPaths.swift` skip the conversion gap when start and all changes are zero. Check: the same filter passes.

## 17. G-planning-funding-forecast-1 Acceptance allows inactive targets

- [x] 17.1 Add `Tests/VeyrandiCoreTests/Planning/FundingAcceptanceBoundaryTests.swift` cases: a mutation adding an allocation to an archived target, and one adding an allocation to a trashed target, throw `invalidState`; a reassignment to an allocation of an archived target throws `invalidState`. Red: all are accepted when backing suffices. Check: `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter FundingAcceptanceBoundaryTests`.
- [x] 17.2 In `Sources/VeyrandiCore/Domain/Planning/FundingAcceptance.swift` require each new allocation target and each new reassignment destination target to exist in the records and be active, before evaluation. Check: the same filter passes.

## 18. F362 Trashed targets and allocations still count

- [x] 18.1 Add `Tests/VeyrandiCoreTests/Planning/FundingEngineBoundaryTests.swift` cases: read construction throws `invalidState` for an effective allocation under a trashed target and for an effective consumption of a trashed allocation. Red: both keep their claims. Check which existing tests build such a state before the fix. Check: `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter FundingEngineBoundaryTests`.
- [x] 18.2 In `Sources/VeyrandiCore/Domain/Planning/FundingRead.swift` `FundingRecords.validate` reject both inconsistencies. Fix an existing fixture only when it builds an inconsistent store, and note it in evidence.md. Check: the same filter passes.

## 19. F379 Zero-remaining allocations create gaps

- [x] 19.1 Add `Tests/VeyrandiCoreTests/Planning/FundingEngineBoundaryTests.swift` cases: a fully consumed foreign-currency allocation without a rate and a fully released allocation on an archived source unit leave the run complete. Red: a conversion gap and a balance gap. Check: `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter FundingEngineBoundaryTests`.
- [x] 19.2 In `Sources/VeyrandiCore/Domain/Planning/FundingBackingState.swift` `resolveAllocations`, record the outstanding value and skip `reserve` when it is zero. Check: the same filter passes.

## 20. F377 Misleading balance gap for an ineligible source

- [x] 20.1 Add a `Tests/VeyrandiCoreTests/Planning/FundingEngineBoundaryTests.swift` case: an allocation with money outstanding on a unit of an archived account reports an ineligible-source gap, and an eligible unit without a balance still reports a balance gap. Red: `.balance` is reported for the archived unit. Check: `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter FundingEngineBoundaryTests`.
- [x] 20.2 Add `FundingGap.ineligibleSource` in `Sources/VeyrandiCore/Domain/Planning/FundingRun.swift` and report it from `reserve` in `Sources/VeyrandiCore/Domain/Planning/FundingBackingState.swift` when the unit is in the excluded list. Update `docs/business-models.md` if it lists the gap cases. Check: the same filter passes.

## 21. G-planning-funding-forecast-6 Zero reserve hides a missing target

- [x] 21.1 Add a `Tests/VeyrandiCoreTests/Planning/FundingContributionTests.swift` case: a top-up target with a zero minimum reserve and no target amount reports "missing target amount" and a nil remaining need. Red: need 0 and no unavailable reason. Check: `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter FundingContributionTests`.
- [x] 21.2 In `Sources/VeyrandiCore/Domain/Planning/FundingContributionCalculation.swift` use the reserve as the desired amount only when it is positive. Check: the same filter passes.

## 22. F369 Fixed and recurring policies ignore a funded target

- [x] 22.1 Add `Tests/VeyrandiCoreTests/Planning/FundingContributionTests.swift` cases: a fully funded target gets no fixed and no recurring suggestion; a target with need and no target amount still gets the stated fixed amount. Red: suggestions exist for a funded target. Check: `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter FundingContributionTests`.
- [x] 22.2 In `Sources/VeyrandiCore/Domain/Planning/FundingContributionCalculation.swift` return an empty result from `fixed` and `recurring` when the known need is zero. Add the rule to the Funding section of `docs/financial-engines.md`. Check: the same filter passes.

## 23. F381 Proposals acceptance rejects during shortage

- [x] 23.1 Create `Tests/VeyrandiCoreTests/Planning/FundingProposalBoundaryTests.swift`: with units 100 EUR and 100 EUR and a 150 EUR allocation on the first unit (shortage 50), `propose` suggests 0 with no assignment. Add a helper that accepts every non-empty proposal of a run and use it in this test. Red: 30 is suggested and acceptance throws. Check: `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter FundingProposalBoundaryTests`.
- [x] 23.2 In `Sources/VeyrandiCore/Domain/Planning/FundingProposalState.swift` start with zero available capacity when `run.exactShortage` is nonzero. Add `A proposal suggests no money while a shortage exists` to the Funding section of `docs/financial-engines.md`. Check: the same filter passes.

## 24. F363 Reserve tier in proposal order

- [x] 24.1 Add a `Tests/VeyrandiCoreTests/Planning/FundingProposalBoundaryTests.swift` case: a priority 0 target with a minimum reserve and a priority 100 target without one, with capacity for one, funds the priority 100 target; equal priority uses explicit order, then id. Red: the reserve target is funded first. Check: `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter FundingProposalBoundaryTests`.
- [x] 24.2 Remove the reserve comparison from `ordered` in `Sources/VeyrandiCore/Domain/Planning/FundingProposalState.swift`. Add the order statement to `docs/financial-engines.md` if missing. Check: the same filter passes.

## 25. G-planning-funding-forecast-2 All-or-nothing shortage

- [x] 25.1 Add `Tests/VeyrandiCoreTests/Planning/FundingProposalBoundaryTests.swift` cases on the default `allowPartial` path: available 70 and request 80 suggests 0 with shortage 10; available 70 and request 30 has shortage 0; a sub-minor capacity floors. Red: shortage is 80. Check: `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter FundingProposalBoundaryTests`.
- [x] 25.2 In `Sources/VeyrandiCore/Domain/Planning/FundingProposalState.swift` compute shortage from the floored coverable amount, not from the suggestion. The `docs/domain-model.md` worked example already states the rule; check it matches. Check: the same filter passes.

## 26. F364 Proposal throws without a target-currency rate

- [x] 26.1 Add a `Tests/VeyrandiCoreTests/Planning/FundingProposalBoundaryTests.swift` case: a USD request for a EUR target with a reporting rate but no USD/EUR rate returns a proposal whose assignment has no target estimate. Red: `currencyMismatch`. Check: `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter FundingProposalBoundaryTests`.
- [x] 26.2 In `assignment(_:suggested:)` of `Sources/VeyrandiCore/Domain/Planning/FundingProposalState.swift` return the assignment without an estimate when no direct rate exists. Check: the same filter passes.

## 27. F648 Independently rounded displays

- [x] 27.1 Add a `Tests/VeyrandiCoreTests/Planning/FundingEngineBoundaryTests.swift` case with exact available 0.015, assigned 0.005 and unassigned 0.010 (sub-minor FX remainders) that asserts the documented rounding of each display and that exact values stay exposed. Red: shares the red of group 28 for available; assigned stays half-even. Check: `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter FundingEngineBoundaryTests`.
- [x] 27.2 Document in the Funding section of `docs/financial-engines.md` that available, assigned and unassigned are independent displays that can differ from exact arithmetic by less than one minor unit. TDD is not applicable to the documentation part. Check: the same filter passes.

## 28. G-planning-funding-forecast-4 Display rounding exceeds assignable money

- [x] 28.1 Add a `Tests/VeyrandiCoreTests/Planning/FundingEngineBoundaryTests.swift` case: exact unassigned 10.006 EUR displays 10.00 and an allocation of 10.00 is accepted. Red: 10.01 is displayed and an allocation of 10.01 is rejected. Check: `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter FundingEngineBoundaryTests`.
- [x] 28.2 In `Sources/VeyrandiCore/Domain/Planning/FundingRun.swift` quantize `available` and `unassigned` with `.floor`. Check: the same filter passes. Done in 6a8932c with F648.

## 29. F361 Consumption rate dated by the cutoff

- [x] 29.1 Add `Tests/VeyrandiCoreTests/Planning/FundingConsumptionTests.swift` cases: a foreign-currency use of an actual dated after the cutoff converts with a rate dated that day; a rate dated after the actual but before the cutoff throws `currencyMismatch`. Red: the first throws and the second converts. Check: `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter FundingConsumptionTests`.
- [x] 29.2 In `Sources/VeyrandiCore/Domain/Planning/FundingUseResolution.swift` pass the component financial date as `asOf` to `consumptionValue`. Check: the same filter passes.

## 30. F832 GoalProgress tests

- [x] 30.1 Create `Tests/VeyrandiCoreTests/Planning/GoalProgressBoundaryTests.swift` with cases that hold under the final contract: ratio value for a positive target, ratio nil for a zero target, inactive goal gap, target-less goal, incomplete funding gap, overfunding and a two-currency allocation set with rates. The FX failure cases are in groups 32 and 33. Cases that match current behavior pass at once (no red). Check: `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter GoalProgressBoundaryTests`.
- [x] 30.2 No production change. A test-gap issue has one task.

## 31. F368 Goal progress ignores funding shortage (uncertain)

- [x] 31.1 Add a `Tests/VeyrandiCoreTests/Planning/GoalProgressBoundaryTests.swift` case: a funding run with positive `exactShortage` yields the gap "funding shortage" and a partial result; a run without shortage has no such gap. Red: no gap. Check: `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter GoalProgressBoundaryTests`.
- [x] 31.2 In `Sources/VeyrandiCore/Domain/Planning/GoalProgress.swift` add the gap when `funding.exactShortage` is positive. Document that funded means assigned in the Goal progress text of `docs/financial-engines.md` if absent. Check: the same filter passes.

## 32. F367 Goal progress depends on reporting-currency FX

- [x] 32.1 Add `Tests/VeyrandiCoreTests/Planning/GoalProgressBoundaryTests.swift` cases: 500 USD target, 300 USD allocation, EUR reporting, no rate gives funded 300 USD, needed 200 USD and no gap; a EUR allocation without a EUR/USD rate gives a gap naming EUR/USD and unavailable needed, overfunded and ratio. Red: funded is 0 EUR with two gaps. Check: `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter GoalProgressBoundaryTests`.
- [x] 32.2 Rewrite the conversion in `Sources/VeyrandiCore/Domain/Planning/GoalProgress.swift` to use the target currency when the target has an amount, name the pair in the allocation gap, and set the formula to `goal-progress-v2`. Update the `goal-progress-v1` references found by `rg goal-progress-v1`. Check: the same filter passes.

## 33. F385 Zero allocations and reporting currency

- [x] 33.1 Add `Tests/VeyrandiCoreTests/Planning/GoalProgressBoundaryTests.swift` cases: a fully consumed EUR allocation for a USD target without a rate leaves progress complete; a context with another reporting currency than the funding run throws `invalidValue`. Red: a gap and no throw. Check: `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter GoalProgressBoundaryTests`.
- [x] 33.2 In `Sources/VeyrandiCore/Domain/Planning/GoalProgress.swift` skip zero-outstanding allocations and compare `context.reportingCurrency` with `funding.read.reportingCurrency` in the basis guard. Check: the same filter passes.

## 34. G-planning-funding-forecast-7 Assignment estimate is not used (uncertain)

- [x] 34.1 Add a `Tests/VeyrandiCoreTests/Planning/GoalProgressBoundaryTests.swift` case: an allocation with a retained estimate and a different live context rate yields funded at the live rate. The test pins current behavior, so it is expected to pass (no red). Check: `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter GoalProgressBoundaryTests`.
- [x] 34.2 Document in `docs/domain-model.md` that coverage uses live context rates and the retained target estimate is dated evidence. TDD is not applicable to this documentation change; no code changes. Check: the same filter passes.

## 35. G-planning-funding-forecast-11 Same gap for absent target and missing FX

- [x] 35.1 Add a `Tests/VeyrandiCoreTests/Planning/GoalProgressBoundaryTests.swift` case: a target without an amount yields exactly the gap "goal target missing", and funded is in the reporting currency. Red: the gap reads "goal target unavailable". Check: `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter GoalProgressBoundaryTests`.
- [x] 35.2 Rename the gap in `Sources/VeyrandiCore/Domain/Planning/GoalProgress.swift`. The FX case no longer applies because the target is never converted (group 32). Check: the same filter passes.

## 36. F817 Funding eligibility test is weak

- [x] 36.1 Strengthen the eligibility case in `Tests/VeyrandiCoreTests/Planning/FundingEngineBoundaryTests.swift` to assert the exact excluded unit identities, and add cases for an archived account and an archived unit (both excluded). These pass on current code (no red). Check: `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter FundingEngineBoundaryTests`.
- [x] 36.2 No production change. A test-gap issue has one task.

## 37. Final checks

- [x] 37.1 Run the full `swift test --jobs 3 -Xswiftc -warnings-as-errors 2>&1 | grep -E 'Test run with|failed|error:' | head -40` and record the result.
- [x] 37.2 Format changed Swift files with `xcrun swift-format format -i <files>` and run `./tools/lint.sh`.
- [x] 37.3 Run `./tools/openspec.sh validate fix-review-planning-funding-forecast --strict --no-interactive`, complete evidence.md for every issue, and run `git diff --check`.
