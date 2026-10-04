# Capital and analytics audit evidence

## Scope

Review baseline: `0fc780f..3f69424`. Review covered the domain records and public
engines in Capital and Analytics, plus integration evidence matching. It checked
dated debt accrual, payoff, installments, deposits, holdings, lot basis, valuation,
allocation, wealth, returns, growth, equivalents, CPI/PPP, distributions, population
comparison and cash retention. This review makes no external legal or tax claims.

Standards review found no separate confirmed privacy, concurrency or dependency
defect in these pure Core modules. Spec review found the defects below.

## Exact payoff accrual

Public boundary: `DebtPayoffEngine.evaluate`.

- Red: `swift test --filter payoffAccrualRetainsSubMinorInterestAcrossPaymentDates`
  ran a compiled runtime test. One test failed with two expectation failures.
  USD 1 at annual rate 0.365 over ten days retained USD 1.01 with one date,
  but USD 1 with an extra zero-budget date. Segment rounding lost interest.
  Log: `.local-output/audit-payoff-red.log`.
- Change: keep accrued interest rational. Quantize display money only.
- Green: `swift test --filter DebtPayoffCalculationTests` passed eight tests.
  Log: `.local-output/audit-payoff-green.log`.

## Return exchange policy

Public boundaries: `PortfolioReturnEngine.timeWeighted` and `moneyWeighted`.

- An initial test build used a nonexistent initializer argument. This compiler
  failure is not red evidence. The test then used `applying(exchangePolicy:)`.
- Red: `swift test --filter returnCalculationsApplyTheCapturedExchangeFreshnessPolicy`
  ran one compiled test with four expectation failures. Both engines used a
  one-year-old rate although the captured maximum age was one day.
  Log: `.local-output/audit-return-policy-red.log`.
- Change: pass the captured exchange policy to dated rate selection.
- Green: `swift test --filter 'DebtPayoffCalculationTests|PortfolioReturnTests'`
  passed 15 tests in two suites. Log: `.local-output/audit-capital-return-green.log`.

## Linked balanced debt principal

Public boundaries: `DebtEngine.evaluate` and `evaluatePortfolio`.

- Red: `swift test --filter DebtBalancedSettlementTests` ran two tests. The valid
  owed debt payment threw `debt settlement direction`; the failure-case test passed.
  Log: `.local-output/audit-balanced-debt-red.log`.
- Change: a balanced principal settlement resolves the explicit liability account
  side. Owed debt uses positive liability movement; a receivable uses negative
  position movement. Missing anchor, wrong anchor and reversed movement fail.
  A claim cannot exceed that linked side.
- Green: the same command passed two tests.
  Log: `.local-output/audit-balanced-debt-green.log`.
- Red for the next slice: `swift test --filter portfolioCapsClaimsAgainstTheSameLinkedLiabilitySide`
  failed one test. Two debts each claimed 30 from the same 40 liability side of
  a 100 component. The component-wide cap alone accepted the reuse.
  Log: `.local-output/audit-balanced-debt-global-red.log`.
- Change: portfolio validation retains a separate cap for each component and linked
  liability account, plus the component-wide cap.
- Green: `swift test --filter 'DebtBalancedSettlementTests|DebtCalculationTests|DebtPayoffCalculationTests|PortfolioReturnTests'`
  passed 24 tests in four suites. Log: `.local-output/audit-capital-all-green.log`.

## Portfolio allocation provenance and policy

Public boundary: `PortfolioAllocationEngine.evaluate`.

- Red: `swift test --filter allocationRetainsValuationInputsAndRequiresTheSameExchangePolicy`
  ran one compiled test with three expectation failures. The result lost the two
  captured valuation inputs and accepted a different exchange policy.
  Log: `.local-output/audit-allocation-red.log`.

- Change: allocation requires matching exchange policies and returns its merged
  captured context for both available and unavailable results.
- Green: the broader focused command below passed the allocation regression.

## Combined domain verification

`swift test --filter 'DebtBalancedSettlementTests|DebtCalculationTests|DebtPayoffCalculationTests|AssetValuationCalculationTests|PortfolioReturnTests|CapitalGrowthTests|CashRetentionTests|CashRetentionMixedTransfersTests|CostBasisCalculationTests|CostBasisHistoryTests|DepositCalculationTests|NetWorthCalculationTests|DistributionTests|StatisticalComparisonTests|PriceAlignmentTests|FinancialEquivalentTests|EvidenceMatchingTests'`
passed 76 tests in 17 suites. This run also proves distinct linked liability sides
remain valid, receivable orientation is valid, and wrong direction, wrong anchor,
local side overclaim and shared-side portfolio overclaim fail. Log:
`.local-output/audit-capital-analytics-green.log`.

Focused tests support the red/green cycle. The parent runs the final repository,
static analysis, Simulator build and all-layer test gates after integration.

`swift test --filter 'DebtBalancedSettlementTests|AssetValuationCalculationTests'`
passed ten tests in two suites after the allocation regression also checked
unavailable FX output provenance. Log: `.local-output/audit-capital-boundary-green.log`.

`./tools/openspec.sh validate audit-financial-engine-integrity --strict` passed
with the explicit linked-side portfolio scenarios. `git diff --check` passed
for the owned source, test and evidence paths.

## Rejected final review finding: mixed-currency debt component

The last independent review proposed changing `actualLimit` to accept a balanced
component with a liability leg in EUR and a cash leg in USD. This is not an
accepted input under the current ledger contract. The canonical requirement
`Balanced card principal settlement` explicitly requires same-currency debt
principal movements and separate foreign-currency parts. `LedgerEvent` validates
mixed denominations only for `transferPrincipal`. A mixed `debtPrincipal` fails
before it can reach the debt engine; an ordinary transfer is a different purpose.

The parent tested the exact proposed event at its public construction boundary
in the isolated review checkout. The compiled probe creates debt principal EUR 40,
a linked-side movement EUR +40, cash USD -50 and accepted EUR/USD 1.25.
`swift test --scratch-path .local-output/review-probe-final-build --filter
DebtForeignLegReviewProbeTests` passed one test in one suite, asserting
`invalidValue("mixed-denomination component needs separate parts")`.
Log: `.local-output/audit-review/debt-foreign-leg-probe-final.log`.

The first probe attempt wrote to a wrong checkout-relative path; its empty
filter was not used as evidence. The successful run above compiled and ran the
named public-boundary test. The temporary probe is isolated and is not a product
or regression-test change. No production code was changed for this rejected
finding. Supporting foreign-currency payment inputs and settlement exchange
bases remains distinct from permitting mixed denominations in one debt component.
