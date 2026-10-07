# Evidence

Record each issue after its test is red and its fix is green. Use the real command output; do not record a result that was not observed.

| issue | test | command | red | green |
| ----- | ---- | ------- | --- | ----- |
| F325 | BudgetCashFundingTests (4 tests) | `swift test --filter BudgetCashFundingTests` | 3 of 4 failed: capacity was a known 0 with no gap | all 4 pass |
| F324 | BudgetCashFundingTests.cardPurchaseReassignedToRepaymentReserveKeepsFullCapacity | `swift test --filter BudgetCashFundingTests` | capacity 60 instead of 100, ratio 40/60 | pass; envelope reassignment case stays 60 |
| F326 | BudgetCashFundingTests.missingBalanceOfAnUnrelatedUnitKeepsCapacityKnown, conversionGapOfAnUnrelatedCurrencyKeepsCapacityKnown, missingBalanceOfTheAllocationSourceLeavesCapacityUnknown | `swift test --filter BudgetCashFundingTests` | two unrelated-gap cases: capacity nil and gap raised | all 9 pass; source-unit case still blocks |
