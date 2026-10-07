# Evidence

| issue | test | command | red | green |
| --- | --- | --- | --- | --- |
| F794 | DebtAccrualTests (4 tests) | `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter 'DebtAccrualTests'` | not applicable: tests-only, pin existing behavior | 4 tests pass: two-term interest 6000/73, term gap, overlap, noncash waiver above owed interest rejected |
| G-capital-debt-2 | feeChargedAfterOpeningCanBeWaived, feeIsChargedBeforeSameDayPayment, feesAddToInitialFeesAndLaterChargesWaitForTheirDate, feeDatedBeforeOpeningOrInAnotherCurrencyFails, feeChargesRejectNegativeAndSubMinorAmounts | `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter 'DebtCalculationTests'` | 6 issues: waiver threw noncash debt settlement, same-day payment left fees 25, later charges ignored, early or foreign-currency fee accepted | 11 tests pass |
| F311 | repaidLoanAccruesNothingAfterItsLastTermEnded, zeroPrincipalDebtWithoutTermsAccruesZero, portfolioKeepsARepaidLoanAfterItsLastTerm | `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter 'DebtCalculationTests'` | 3 tests fail with missingReference(debt rate interval) | 14 tests pass; repaid loan keeps interest 20/73 and accrues nothing after its last term |
