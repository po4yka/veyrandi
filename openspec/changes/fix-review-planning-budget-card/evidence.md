# Evidence

Record each issue after its test is red and its fix is green. Use the real command output; do not record a result that was not observed.

| issue | test | command | red | green |
| ----- | ---- | ------- | --- | ----- |
| F325 | BudgetCashFundingTests (4 tests) | `swift test --filter BudgetCashFundingTests` | 3 of 4 failed: capacity was a known 0 with no gap | all 4 pass |
| F324 | BudgetCashFundingTests.cardPurchaseReassignedToRepaymentReserveKeepsFullCapacity | `swift test --filter BudgetCashFundingTests` | capacity 60 instead of 100, ratio 40/60 | pass; envelope reassignment case stays 60 |
| F326 | BudgetCashFundingTests.missingBalanceOfAnUnrelatedUnitKeepsCapacityKnown, conversionGapOfAnUnrelatedCurrencyKeepsCapacityKnown, missingBalanceOfTheAllocationSourceLeavesCapacityUnknown | `swift test --filter BudgetCashFundingTests` | two unrelated-gap cases: capacity nil and gap raised | all 9 pass; source-unit case still blocks |
| G-planning-budget-card-3 | BudgetCaptureTests (4 tests) | `swift test --filter BudgetCaptureTests` | 5 expectations failed: identical context.inputs for different tags, contexts, date basis, descendant flag, closed basis | all 4 pass |
| F803 | BudgetRolloverTests, BudgetSpendingTests (11 tests) | `swift test --filter Budget` | not applicable: coverage added, no failure | all pass on current code |
| F327 | BudgetCashFundingTests.cashModeRejectsAPeriodLimit, cashModeRejectsRollover, expenseModeRejectsCashFunding, validCashPeriodReportsZeroCarry | `swift test --filter BudgetCashFundingTests` | 3 of 4 failed: no error was thrown (zero-carry case already passed) | all pass |
| F332 | BudgetRolloverTests.carryFromAnUnfinishedPeriodIsProvisionalAndPassesOn (+ ended-period and no-rollover controls) | `swift test --filter BudgetRolloverTests` | no provisional gap was raised | pass; controls raise no gap |
| F331 | BudgetThresholdTests (3 tests) | `swift test --filter BudgetThresholdTests` | limit 100 with carry -150: capacityExhausted false and reaches(1) nil | pass; zero limit and zero spending stay nil |
| F333 | BudgetPeriodBoundaryTests (5 tests) | `swift test --filter BudgetPeriodBoundaryTests` | monthly Dec 9999, years(9000) and daily-at-limit threw outOfRange; year 1 anchor and Int.max cycle already behaved | all 5 pass |
| F319 | BudgetLifecycleTests.trashedPeriodOverlappingAnActiveOneIsIgnored, twoActiveOverlappingPeriodsStillThrow | `swift test --filter BudgetLifecycleTests` | trashed overlapping period threw "overlapping budget periods" | both pass; active overlap still throws |
| F320 | BudgetSpendingTests.incomeWithoutTheSelectedDateRaisesNoGap, expenseWithoutTheSelectedDateRaisesTheGapInEveryPeriod | `swift test --filter BudgetSpendingTests` | income event without a bank date raised "budget missing date" | both pass |
| F351 | BudgetAssociationTests (8 tests) | `swift test --filter BudgetAssociationTests` | 7 of 8 failed: tag links on component, event and split and a context link on an event did not match; an apportioned link raised no gap; links to a missing event were accepted (the trashed-link case already passed) | all 8 pass |
| F329 | BudgetSpendingTests.unclassifiedRefundIsAGapWhenARuleRestrictsByCategory, unclassifiedRefundReducesSpendingWithoutCategoryRules | `swift test --filter BudgetSpendingTests` | silent spending 100 with no "budget unclassified refund" gap | both pass; no-rule case gives 80 and no gap |
| G-planning-budget-card-4 | BudgetGapTests.gapsBelongToTheirOwnPeriod, resultGapsAreTheUnionOfPeriodGaps | `swift test --filter BudgetGapTests` | gaps were global strings without a period id and both periods looked complete (6 expectations failed) | both pass; RemainingBudgetRegressionTests rule-review assertion now matches by prefix |
| F322 | BudgetLifecycleTests.archivedIncludeRuleStillRestrictsSpending, trashedRulesHaveNoEffect | `swift test --filter BudgetLifecycleTests` | archived include rule ignored: spending 65 instead of 25 (trashed case already passed) | both pass |
| F321 | BudgetRulePriorityTests (4 tests) | `swift test --filter BudgetRulePriorityTests` | include priority 1 with exclude priority 5 gave spending 0 instead of 40 (the other three cases already passed) | all 4 pass |
