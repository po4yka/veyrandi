# Evidence

Record each behavior test with its real command and observed red and green result. TDD is not applicable to performance-only and documentation-only items; note the check used instead.

| issue | test | command | red | green |
| --- | --- | --- | --- | --- |
| F515 | BracketedRootSolverTests.evaluationFailureKeepsTheCauseOfTheThrownError; PortfolioReturnTests.longHorizonUnderflowReportsTheNonfiniteCause | swift test --jobs 3 -Xswiftc -warnings-as-errors --filter 'BracketedRootSolverTests|PortfolioReturnTests' | 4 issues with a stub cause that is always nil | 17 tests passed |
| F512 | CapitalGrowthTests.longMonthlyScenariosReachTheDocumentedPeriodLimit; aTerminatingProductIsNeverRounded | swift test --jobs 3 -Xswiftc -warnings-as-errors --filter CapitalGrowthTests | terminating-product test failed on the missing policy; the 480/4096-period test did not finish within 100 s on exact rationals and was killed | 5 tests passed (about 5.6 s) |
| G-analytics-6 | CapitalGrowthTests.emptyScenarioAndUnfundedWithdrawalAreDistinct; costsThatExceedCapitalStopThePathAndKeepEarlierPeriods; aRepeatedDateIsStillInvalidInput | swift test --jobs 3 -Xswiftc -warnings-as-errors --filter CapitalGrowthTests | first two threw invalidValue(unfunded growth withdrawal / costs); repeated-date test passed | 7 tests passed |
| F812 | CapitalGrowthTests.alignedScenariosGiveNominalDifferencesPerDate; unalignedScenariosAreReportedAsAGap; aLossPeriodPaysNoTaxAndANegativeReturnReducesCapital; aTerminatingProductIsNeverRounded (115.5 compounding) | swift test --jobs 3 -Xswiftc -warnings-as-errors --filter CapitalGrowthTests | no red expected: test-gap group, passes on the fixed code of groups 2 and 3 | 10 tests passed |
| F496 | CashRetentionTests.eventsAfterTheWindowEndDoNotChangeTheResult; anOpeningAfterTheWindowEndIsNotApplied | swift test --jobs 3 -Xswiftc -warnings-as-errors --filter CashRetention | 3 issues: the November event changed retained, summaries and remaining; the window-end gap was absent | 8 tests passed |
