# Tasks

## 1. Latest rate in force on the financial date (E1)

- [x] 1.1 Add `FXLatestInForceTests` for the scenarios "Caller behind the bank day" and "Table in force on the financial date". Observe red on the service before the change.
- [x] 1.2 Add the dated read to `FXRateService.read`. Check: the tests of 1.1 and `FXLatestCutoffTests` pass.

## 2. Single date within the retrieval day (E3)

- [x] 2.1 Add tests in `FXRangeTests` for the scenarios "Caller ahead of UTC" and "NBG date far ahead". Observe red before the change.
- [x] 2.2 Clamp the single date in `FXProviderClient.requestSpans`. Check: the tests of 2.1 pass.

## 3. Federal Reserve download link parameters (E4)

- [x] 3.1 Change the assertions in `FXRangeTests` and `FXRequestShapeTests` to the published form. Observe red before the change.
- [x] 3.2 Send month/day/year dates, an empty `lastobs` and no `type`. Check: the tests of 3.1 pass.

## 4. Treasury snapshot (E2)

- [x] 4.1 Check the public data with read-only requests and record the result in design.md. Add `FXRealPayloadTests.treasuryLatestReadsTheRealAnswerShape`. No source change.
