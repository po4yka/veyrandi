# Evidence

Record each behavior test with its real command and observed red and green result. TDD is not applicable to dead-code removal and documentation-only items; note the check used instead.

| issue | test | command | red | green |
| --- | --- | --- | --- | --- |
| F360 | absentReplacementMarksOnlyTheReplacedAssumptionCurrency, absentReplacementWithoutAmountMarksEveryPath, coverageOutsideHorizonMarksObligationAndActualCurrencies | swift test --jobs 3 -Xswiftc -warnings-as-errors --filter ForecastRunBoundaryTests | 3 tests failed: USD native path reported complete or EUR-only partial | 11 tests passed |
| G-planning-funding-forecast-8 | startingBasisNetsEveryFinancialUnitIncludingLiabilities | swift test --jobs 3 -Xswiftc -warnings-as-errors --filter ForecastRunBoundaryTests | none (pins current behavior; uncertain finding is a missing rule, documented net-position basis) | 12 tests passed |
| F373 | movementOnUnitWithoutFinancialEffectIsRejected | swift test --jobs 3 -Xswiftc -warnings-as-errors --filter ForecastRunBoundaryTests | no error thrown, the -100 flow entered the path | 13 tests passed |
| F380 | disputeBeyondRemainingAfterFutureCoverageDoesNotAbortForecast, disputedAmountInAnotherCurrencyStillFailsForecast | swift test --jobs 3 -Xswiftc -warnings-as-errors --filter ForecastRunBoundaryTests | first test threw outOfRange(disputed obligation) | 15 tests passed |
| F642 | entryPrecisionRejectsSubMinorUnitInput | swift test --jobs 3 -Xswiftc -warnings-as-errors --filter FundingTests | 7 expectations failed: no precisionLoss thrown (definition x3, assignment, use, assumption, balance floor) | passes; full suite 533 tests passed, no fixture needed correction; ObligationTerms, DebtDefinition, split bills and business records handed off to their areas |
| G-x-invariants-api-16 | fixedContributionMustUseTheTargetCurrency (shared with G-planning-funding-forecast-5) | swift test --jobs 3 -Xswiftc -warnings-as-errors --filter FundingTests | same as G-planning-funding-forecast-5 | passes; budget limit and statement checks not done (design.md) |
| G-planning-funding-forecast-5 | fixedContributionMustUseTheTargetCurrency, topUpWithoutTargetStaysValidAndReportsMissingTarget | swift test --jobs 3 -Xswiftc -warnings-as-errors --filter FundingTests | 3 expectations failed: mismatched fixed currency accepted | 535 tests passed (full suite) |
