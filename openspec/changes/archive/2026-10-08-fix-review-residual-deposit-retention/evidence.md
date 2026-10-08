# Evidence

TDD applies to every behavior row. A compile error is not red evidence.

| item | test | command | red | green |
| --- | --- | --- | --- | --- |
| F50 | LedgerBoundaryTests.retentionIsCashNeutral | swift test --filter LedgerBoundaryTests | retained deposit with a zero movement throws zero money movement | exposure -500, return +300 and neutral retention give the same balance, 800 from 1000 |
| F50 | LedgerBoundaryTests.retentionWithCashMovementRejected (-200 and +200) | swift test --filter LedgerBoundaryTests | event accepted, no error thrown | invalidValue retained deposit cash movement for both signs |
| F50 | LedgerBoundaryTests.retentionNeedsNoConversion (EUR component, USD unit) | swift test --filter LedgerBoundaryTests | zero money movement thrown | event accepted without a conversion basis |
| F50 | LedgerBoundaryTests.zeroMovementRejected (expense, fee, exposure, return) | swift test --filter LedgerBoundaryTests | n/a, passed before: the old AccountMovement init rejected zero | passes: LedgerEvent now rejects zero movement on these purposes (rule moved, not weakened) |
| F50 | LedgerActivityTests.classification, retained deposit row (component 7, movement 0) | swift test --filter LedgerActivityTests | n/a, assertion changed because the old row used a -7 movement, which is now a second cash outflow and is rejected | expenses 7, refunds 0, income 0 |
| F50 | FinancialReportCashFlowTests.retainedDepositIsAnExpenseWithoutCashFlow | swift test --filter FinancialReportCashFlowTests | invalidValue report movement total | one expense row on the holding account, cash flow 0; outflow 500, inflow 300, net cash -200, net spending 200 |
| F50 | BudgetSpendingTests.accountRuleCountsARetainedDepositOnItsOwnAccount | swift test --filter BudgetSpendingTests | n/a, passes without a code change | account budget counts 200 |
| F50 | DepositRetentionTests.exposureThenPartialReturnThenRetentionCountsTheCashOnce | swift test --filter DepositRetentionTests | n/a, passes without a planning code change (PlanActualState already counted gross once and consumed at retention); it could not be written consistently before, because the ledger forced a second outflow | gross 500, refunded 300, net cash 200, consumed 200, refundable exposure 0, no gap, ledger balance 800 from 1000 |
| F50 | FundingConsumptionTests: FundingDepositRetentionTests.aDepositExposureConsumesTheFundingThatPaidIt and aRetainedDepositCannotConsumeFundingAgain | swift test --filter FundingDepositRetentionTests | n/a, pass on arrival: a zero movement is never outgoing; the allowed-purpose set cleanup is behavior-neutral | exposure of 200 leaves 100 outstanding; consuming a retained deposit throws missingReference funding consumption actual |
| F50 | CashRetentionTests.retainedDepositAfterAnExposureConsumesNoCashAgain | swift test --filter CashRetentionTests | Expectation failed: default spending purposes still contained retainedDeposit | request lacks retainedDeposit; only the exposure consumed 500; no gap, no deficit |

## Final gate

- `swift test --jobs 4 -Xswiftc -warnings-as-errors`: 1642 tests in 265 suites passed.
- `./tools/lint.sh`: no violation.
- `./tools/openspec.sh validate fix-review-residual-deposit-retention --strict --no-interactive`: valid.
- `./tools/check-specs.sh`: this change passes. The one failing item is the archived `fix-review-reporting-ui-app` change, which has two open tasks (30.5 Simulator run and 30.6 merge of `feat/summary-card`) that predate this change, so `./tools/check.sh` stops at that step on `origin/main` as well.
