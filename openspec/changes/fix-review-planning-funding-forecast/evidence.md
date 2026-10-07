# Evidence

Record each behavior test with its real command and observed red and green result. TDD is not applicable to dead-code removal and documentation-only items; note the check used instead.

| issue | test | command | red | green |
| --- | --- | --- | --- | --- |
| F360 | absentReplacementMarksOnlyTheReplacedAssumptionCurrency, absentReplacementWithoutAmountMarksEveryPath, coverageOutsideHorizonMarksObligationAndActualCurrencies | swift test --jobs 3 -Xswiftc -warnings-as-errors --filter ForecastRunBoundaryTests | 3 tests failed: USD native path reported complete or EUR-only partial | 11 tests passed |
| G-planning-funding-forecast-8 | startingBasisNetsEveryFinancialUnitIncludingLiabilities | swift test --jobs 3 -Xswiftc -warnings-as-errors --filter ForecastRunBoundaryTests | none (pins current behavior; uncertain finding is a missing rule, documented net-position basis) | 12 tests passed |
| F373 | movementOnUnitWithoutFinancialEffectIsRejected | swift test --jobs 3 -Xswiftc -warnings-as-errors --filter ForecastRunBoundaryTests | no error thrown, the -100 flow entered the path | 13 tests passed |
| F380 | disputeBeyondRemainingAfterFutureCoverageDoesNotAbortForecast, disputedAmountInAnotherCurrencyStillFailsForecast | swift test --jobs 3 -Xswiftc -warnings-as-errors --filter ForecastRunBoundaryTests | first test threw outOfRange(disputed obligation) | 15 tests passed |
