> Naming notice (2026-10-06): Product names, paths, and command examples
> below use the current Veyrandi identity. These are normalized historical
> examples, not new command runs. Recorded dates and outcomes are unchanged.
> The original text is retained in `.local-output/veyrandi-rename/originals/`.

# Capital evidence

Owner scope: Domain/Capital, Core Capital tests, this file and
capital-formulas.md. Shared calculation context files came from the parent.
No worker commit, push, repository-wide gate or Simulator action was performed.
Other workers and the owner's DESIGN.md/.omc/wireframe changes were preserved.

## Method and observed red/green

The stable mirror was created with `git archive HEAD | tar -x -C
.local-output/capital-tdd/veyrandi`. Owned source/tests and the parent's common
calculation files were copied into it. The basename remains veyrandi.
The public seams are those in the approved capital spec and design.

Compiling expectation failures below are real red evidence. Compiler failures
before several of these runs are excluded. Initial engine bodies preceded the
full worked-vector matrix. Thus the table does not claim that each initial
algorithm branch had a test-first cycle. Additional vectors are regression
coverage. No correct guard was removed to manufacture red.

All commands below have prefix `swift test --package-path
.local-output/capital-tdd/veyrandi --filter`; exact filters and logs follow.
The final warnings-as-errors run includes every named red regression unchanged.

| Public regression | Red filter/log and observed failure | Green evidence |
| --- | --- | --- |
| installmentCannotUseReceivablePrincipal | CapitalEngineTests; capital-installment-red.log: expected error, none thrown | capital-installment-green.log: one test passed |
| missingDebtRatesCannotAssertZeroInterest | DebtCalculationTests\|CostBasisCalculationTests; capital-debt-cost-red3.log: missing rates asserted zero interest | capital-debt-cost-green.log: two tests passed |
| disposalCannotUseFutureAcquisition | same red3 log: a future lot funded the sale | same green log |
| namedThirty360AccruesOneEconomicSegment | namedThirty360AccruesOneEconomicSegment; capital-daycount-red.log: expected 2, daily partition differed | capital-daycount-green.log |
| depositFlowOutsideAgreementIsRejected | depositFlowOutsideAgreementIsRejected\|AssetValuationCalculationTests; capital-deposit-holding-allocation-red.log: outside flow accepted | capital-initial-green.log: seven tests passed |
| unknownOpeningCostRetainsCoverageGap | same red log: no gap retained | same initial green log |
| allocationRejectsDuplicatePositionValuation | same red log: duplicate valuation doubled the portfolio | same initial green log |
| alreadyPaidDebtDoesNotRequireAnotherBudget | alreadyPaidDebtDoesNotRequireAnotherBudget\|excessiveEconomicInputFailsInsteadOfPartialTotal; capital-payoff-networth-red2.log: unnecessary budget gap | capital-payoff-networth-green.log |
| excessiveEconomicInputFailsInsteadOfPartialTotal | same red2 log: 4097 positions were accepted | same green log |
| payoffUsesNamedSegmentDayCount | payoffUsesNamedSegmentDayCount; capital-payoff-daycount-red.log: expected 1002 remainder | final owned run |
| acceptedFutureWaiverReplacesPlannedPayment | acceptedFutureWaiverReplacesPlannedPayment; capital-payoff-future-red.log: not complete, budget gap | final owned run |
| subMinorDebtCannotBecomeCompletedThroughDisplayRounding | same-name filter; capital-payoff-subminor-red.log: displayed zero asserted completion | capital-payoff-subminor-green.log: eight tests passed |
| historicalDisposalBeforePositionAnchorRetainsExactOpeningRemainder | historicalDisposalBeforePositionAnchorRetainsExactOpeningRemainder\|emptyPositionHasKnownEmptyCostInventory; capital-history-anchor-red2.log: rejected opening quantity | capital-history-anchor-green.log: 33 tests passed |
| emptyPositionHasKnownEmptyCostInventory | same red2 log: missing currency error for an empty position | same green log |
| excessWriteOffCannotCreateCashCredit | same-name filter; capital-writeoff-red.log: excess write-off created credit | capital-final-tests.log: 35 tests passed |
| commonBudgetPaysMixedCurrencyLoansWithCapturedFX | same-name filter; capital-payoff-fx-red2.log: currency mismatch | capital-fx-green.log: 36 tests passed |
| knownAcquisitionIntoEmptyPositionDoesNotInventUnknownBasis | same-name filter; capital-empty-acquisition-red.log: known acquisition kept nil basis and an unknown gap | final owned run |
| zeroPrincipalDoesNotHideExplicitFutureFee | same-name filter; capital-closed-fee-red.log: completed run ignored the future fee | final owned run |

The final command is:

```sh
swift test --package-path .local-output/capital-tdd/veyrandi \
  -Xswiftc -warnings-as-errors \
  --filter 'Capital|DebtCalculation|DebtPayoffCalculation|CostBasis|DepositCalculation|AssetValuationCalculation|NetWorthCalculation'
```

Observed result: **40 tests in 10 suites passed** in
.local-output/capital-accepted-final-tests.log. This includes seven existing Capital
model/lifecycle regressions. The focused lane is worker evidence, not a substitute
for the parent's combined checks.

## Scenario mapping

- Dated principal 100 with cash payments 70 and 40: zero principal, credit 10,
  paid 110; actual references and captured inputs retained.
- Wrong actual direction and cross-debt use 60 + 60 against actual 100 fail.
- Mixed principal 100, interest 3 and fees 2 use separate actual components and
  reconcile their typed debt portions to total paid 105.
- Named 30/360 ISDA Jan29-Jan31 accrues one economic segment; debt and payoff
  both use numerator 2. Missing rates do not assert zero cost.
- Minimums precede avalanche/snowball extra payments; infeasible minimums and
  paused negative amortization are disclosed. Future accepted waiver replaces
  the scenario payment. Exact sub-minor debt prevents false completion.
- Mixed USD/EUR loans use one USD budget under the captured multiplier, while
  balances and payment basis remain in native currency.
- A zero principal balance still processes an explicit future fee.
- Installments 100 / 3 are 33.33, 33.33, 33.34 and charges remain separate.
  Annuity 1000 at period rate 0.01 over three periods pays 340.02, 340.02 and
  340.03. Interest is 10, 6.70 and 3.37; the last residual is zero.
- Simple deposit 1000 at 10% over 365 ACT days gives gross 100, user tax 10,
  terminal 1090 and no received-interest record. Four 30E/360 quarters at 12%
  give exact 1125.50881. A dated top-up changes the segment balance. Early close
  replacement rate changes the estimate without an actual movement.
- Split 2-to-4 keeps total basis 100; ownership 0.5 remains separate. Unknown
  opening basis and stale provider price are explicit gaps/unavailable values.
  A known acquisition into an empty position starts a known basis.
- FIFO, average and selected-lot policies give independently derived basis 60,
  64 and 70 for the documented two-lot sale. A partial sale keeps 100/3 and 200/3.
  Future disposal is excluded; pre-anchor disposal is included. Reviewed
  conversion conserves exact lot basis and quantity. Zero position is empty.
- Portfolio duplicate positions fail. Equal linked account/debt values count
  once. Conflicting economic values fail; unknown property retains a gap and
  goals contribute no net worth.

## Quality and completion boundary

Owned SwiftLint was invoked with SCRIPT_INPUT_FILE_COUNT and
SCRIPT_INPUT_FILE_N set to the exact Capital source/test inventory, then
`swiftlint lint --strict --quiet --use-script-input-files`. Formatter validation
uses `xcrun swift-format lint --strict` with the same explicit file list.
Observed final results: both commands exited 0 for the 50 owned Swift files.
Logs are .local-output/capital-accepted-lint.log and
.local-output/capital-accepted-format.log. No lint baseline or suppression was
added. Source arithmetic never converts money to Double.

The parent owns complete gates, semantic import checks, combined integration,
OpenSpec task completion/archive, final review and Git publication. Core values
do not prove durable posting, storage restart, bank authority, UI or sync.
