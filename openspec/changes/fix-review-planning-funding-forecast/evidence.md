# Evidence

Record each behavior test with its real command and observed red and green result. TDD is not applicable to dead-code removal and documentation-only items; note the check used instead.

| issue | test | command | red | green |
| --- | --- | --- | --- | --- |
| F360 | absentReplacementMarksOnlyTheReplacedAssumptionCurrency, absentReplacementWithoutAmountMarksEveryPath, coverageOutsideHorizonMarksObligationAndActualCurrencies | swift test --jobs 3 -Xswiftc -warnings-as-errors --filter ForecastRunBoundaryTests | 3 tests failed: USD native path reported complete or EUR-only partial | 11 tests passed |
