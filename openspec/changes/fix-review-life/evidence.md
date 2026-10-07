# Evidence

Record each behavior test with its real command and observed red and green result. TDD is not applicable to documentation-only items and to the behavior-preserving index change (F485); note the check used instead.

| issue | test | command | red | green |
| --- | --- | --- | --- | --- |
| F490 | `BillReviewTests/billActualAfterCutoffReturnsGapNotThrow`, `billActualOnCutoffHasSummaryAndNoGap` | `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter 'BillReviewTests'` | first test threw `invalidState("future actual")` | both pass; bill, boundary and audit suites pass (18 tests) |
| G-life-2 | `BillReviewTests/twoBillsCannotOverClaimOneReceivableDebt`, `billsWithinTheDebtPrincipalPassPortfolioValidation`, `portfolioRejectsTheSameBillTwice` | `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter 'BillReviewTests'` | compile failure: no member `validateBillPortfolio` (each bill passes alone in the first test before the call) | all 3 pass; bill, boundary and audit suites pass (21 tests) |
| F818 | `BillReviewTests/receivedAndForgivenSettlementsCannotExceedTheShare`, `inactiveBillIsRejected`, `billActualMustBeTheExpenseOfTheBillTotal`, `billCurrencyWithoutRateReturnsRateGap`, `settlementNeedsASharedShareInItsCurrency` | `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter 'BillReviewTests'` | no red: test-gap item, every guard already holds (the sign case is unreachable because LedgerEvent rejects a positive expense movement; the dispute bound is tested with group 11) | 10 tests pass |
| F470 | `BillReviewTests/removedShareOfAnotherBillIsRejected`, `activeSettlementOfARemovedShareOfTheSameBillIsRejected`, `removedSettlementOfARemovedShareHasNoEffect` | `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter 'BillReviewTests'` | first test: no error thrown for a trashed share of another bill (the other two already held) | all 3 pass; bill, boundary, audit and split bill suites pass (32 tests) |
