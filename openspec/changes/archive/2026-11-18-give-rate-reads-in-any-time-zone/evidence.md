# Evidence

The red column is a run of the new tests on the sources before the fix (the source files reverted with `git apply -R`, the tests unchanged).

| item | test | command | red | green |
| --- | --- | --- | --- | --- |
| E1 | `FXLatestInForceTests` (2 tests), `FXLatestCutoffTests` (6 tests) | `swift test --skip-build --filter "FXLatest"` | `callerBehindTheBankDayGetsTheTableInForceOnTheCallerDay` failed for NBG, CBR and ECB with 9 issues | pass, exit 0 |
| E3 | `FXRangeTests.singleDateAfterTheRetrievalDayAsksForTheRetrievalDay`, `nbgSingleDateReachesOneDayPastTheRetrievalDay` | `swift test --skip-build --filter "FXRangeTests"` | 3 issues and 1 issue | pass, exit 0 |
| E4 | `FXRangeTests.federalReserveWeekendDateReadsTheWindowBeforeIt`, `federalReserveRangeIsOneRequestForTheRange`, `FXRequestShapeTests.federalReserveAndTreasuryDatedReadsBoundTheWindowByTheDate` | `swift test --skip-build --filter "FXRangeTests\|FXRequestShapeTests"` | 2, 4 and 1 issues | pass, exit 0 |
| E2 | `FXRealPayloadTests.treasuryLatestReadsTheRealAnswerShape` | `swift test --skip-build --filter "FXRealPayloadTests"` | not applicable: no defect, the test passes before and after | pass, exit 0 |

Gaps: no live Federal Reserve answer (the endpoint returned an empty body to each of three requests). No iOS build: these files are compiled by `swift build` on macOS.
