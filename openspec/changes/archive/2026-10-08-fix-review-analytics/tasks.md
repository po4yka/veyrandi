# Tasks

Groups follow the issue order of the review file. Each behavior group has a failing-test task, then a fix task; record the real red and green results in evidence.md. A test-gap group has one test task. All commands run in the `fix-analytics` worktree, and the focused command is `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter '<Suite>'`. Order notes: group 5 comes before group 7 because both change the replay loop; group 20 moves the shared fixture cutoff before groups 21 and 27; group 28 adds the CPI `frequency` parameter and updates the CPI tests of group 27 in the same commit.

## 1. F515 Root solver failure cause

- [x] 1.1 Add tests in `BracketedRootSolverTests`: an evaluator that throws `AnalyticError.nonfiniteValue` at the lower endpoint fails with `evaluationFailed` whose evidence cause is `nonfiniteValue` and whose evaluation count is 1; an evaluator that throws a foreign error gives cause `other`. In `PortfolioReturnTests` add a 160-year money-weighted return with bracket lower bound -0.999 and assert the `numericalFailure` evidence cause is `nonfiniteValue`. Red: no `cause` property.
- [x] 1.2 Add `RootEvaluationCause` and `RootFailureEvidence.cause`; map thrown analytic errors in `BisectionSearch.evaluate`. Update the failure table in `docs/numerical-analytics.md`. Check: focused `BracketedRootSolverTests` and `PortfolioReturnTests`.

## 2. F512 Capital growth period limit

- [x] 2.1 Add tests in `CapitalGrowthTests`: 480 monthly periods (capital 10000, contribution 100, return 0.00417, fee rate 0.001, tax 0.15) return 480 points; 4,096 periods with return 0.00417 return 4,096 points; a two-period case with a terminating product reports no rounded period; the policy is retained. Red: the first two throw `outOfRange("rational representation")`.
- [x] 2.2 Quantize closing capital and the inflation factor to 20 decimals half-even after each period; add `stateRounded` to `CapitalGrowthPoint` and the policy to `CapitalGrowthScenario`. Update the growth paragraph in `docs/remaining-financial-calculations.md` and the sentence in `docs/numerical-analytics.md`. Check: focused `CapitalGrowthTests`.

## 3. G-analytics-6 Capital depletion

- [x] 3.1 Rewrite `emptyScenarioAndUnfundedWithdrawalAreDistinct` and add cases: withdrawal larger than capital in period 1 gives an empty path, a depletion with cause withdrawal and the gap "withdrawal exceeds capital: period 1"; a fixed fee of 30 on capital 100 gives capital 70, 40, 10 and a costs depletion at period 4; a repeated date still throws `invalidValue("growth date order")`. Red: the first two throw.
- [x] 3.2 Add `CapitalGrowthDepletion` and make `simulate` stop and return the partial path with the gap; keep the invalid-input throws. Update the growth paragraph in `docs/remaining-financial-calculations.md`. Check: focused `CapitalGrowthTests`.

## 4. F812 Capital growth coverage

- [x] 4.1 Add tests in `CapitalGrowthTests`: `compare` with aligned scenarios returns per-date nominal differences; different dates, a different start and a different currency give the gap "unaligned scenarios"; a depleted scenario compared with a full or truncated one gives the gap "depleted scenario" (group 35); two compounding periods with return 0.10 then 0.05 give 115.5; a period with a loss and tax rate 0.3 has tax 0; a negative return reduces capital. These pass on the fixed code from groups 2 and 3; record that no red is expected.

## 5. F496 Cash retention window

- [x] 5.1 Add a test in `CashRetentionTests`: window January, cutoff December, an expense of 30 dated in November; retained, deficits and gaps equal those of a ledger without the November event. Add a test that an opening after the window end gives "opening after window end". Red: the November event changes the retained amount.
- [x] 5.2 Replay events up to `window.end` in `CashRetentionEngine`; rename the opening gap. Update `docs/remaining-financial-calculations.md` (cash retention paragraph). Check: focused `CashRetentionTests` and `CashRetentionMixedTransfersTests`.

## 6. F815 Same-day ordering coverage

- [x] 6.1 Add `CashRetentionOrderTests` with fixed event IDs and distinct recorded times in the fixture helper: same-day receipt and spend with equal recorded time where the spend ID sorts first; a bulk case of 5,000 same-day receipts evaluated from two input orders with equal results. Red until group 7: the first case gives an unknown origin. Commit this task with group 7.

## 7. F497 Same-day receipt and spend order

- [x] 7.1 In `CashRetentionOrderTests` add: income 100 and expense 60 on one day, expense recorded first; expect known consumed 60 at age 0, unknown 0, retained 40 and no gap; the same two events in the opposite entry order give an equal result; a same-day transfer between receipt and spend on the destination keeps age 0. Red: the first case gives unknown consumed 60 and the gap "unknown consumption origin".
- [x] 7.2 Replace the event sort with the step order of the design (receipts, transfers, spends; recorded time, ID bytes). Document the rule in `docs/remaining-financial-calculations.md`. Check: focused `CashRetentionOrderTests`, `CashRetentionTests`, `CashRetentionMixedTransfersTests`.

## 8. F501 Participating cash units

- [x] 8.1 Add tests in `CashRetentionTests`: an expense on a credit account unit gives no summary, deficit or unmatched gap; a trashed unit adds no gap or summary; a movement on a non-participating unit does not consume. Red: the credit unit gives a deficit and a "missing opening" gap.
- [x] 8.2 Skip units whose record or account lacks financial effect or whose account is not liquid funding; treat transfers to and from such units as in the design. Update the cash retention paragraph of `docs/remaining-financial-calculations.md`. Check: focused cash retention suites.

## 9. F520 Cash retention cost

- [x] 9.1 TDD is not applicable to the lookup and sort-key change; the behavior tests of groups 6 to 8 and the existing suites are the check. Add the 5,000-receipt case to `CashRetentionOrderTests` if it is not already there from group 6.
- [x] 9.2 Index openings by unit once, and compare precomputed UUID byte keys in the sort comparators. Check: focused cash retention suites and the bulk case.

## 10. F498 Window-scoped gaps

- [x] 10.1 Add tests in `CashRetentionTests`: an opening, a January receipt and a matching February spend give no gaps for a February window; an unknown-origin lot consumed in January gives no gap for a February window; an unknown consumption inside the window keeps "unknown consumption origin"; a non-spending purpose consumption adds no gap. Red: the opening gap appears in every case.
- [x] 10.2 Derive gaps after the replay from the eligibility predicate; drop origin gaps for lots; keep balance-fact gaps. Update the affected gap assertions in the existing tests. Document the gap rule in `docs/remaining-financial-calculations.md`. Check: focused cash retention suites.

## 11. G-analytics-9 Purpose sets

- [x] 11.1 Add tests in `CashRetentionTests`: an empty spending set and an empty receipt set each throw `invalidValue("cash retention policy")`; a purpose in both sets is accepted. Red: both construct.
- [x] 11.2 Reject empty sets in `CashRetentionRequest.init`. Check: focused cash retention suites.

## 12. G-analytics-8 Unmatched spending

- [x] 12.1 Add tests in `CashRetentionTests`: no opening, spend 50 on January 3, receipt 200 on January 10 gives unmatched consumed 50, unknown consumed 0, retained 150, no deficit and the gap "unmatched consumption"; an unknown opening of 100 with a spend of 60 gives unknown consumed 60 and unmatched consumed 0. Red: no `unmatchedConsumed` property.
- [x] 12.2 Add `CashReceiptOrigin.unmatchedSpending`, use it in the spending shortage fallback, and add `unmatchedConsumed` to the summary. Update every exhaustive switch and existing assertion that expected unknown consumed for unmatched spending. Update `docs/remaining-financial-calculations.md`. Check: focused cash retention suites.

## 13. F500 Unused transfer weights

- [x] 13.1 Add tests in `CashRetentionMixedTransfersTests`: a reviewed weight for a movement of a trashed transfer event and for a transfer after the window end each add "unused transfer weight"; a used weight adds none; a weight for a non-principal movement still throws. Red: no gap.
- [x] 13.2 Track used weight keys in `CashRetentionState` and add the gaps after the replay. Check: focused `CashRetentionMixedTransfersTests`.

## 14. F499 Multi-leg transfers

- [x] 14.1 Add tests in `CashRetentionMixedTransfersTests`: one source split into two same-currency destinations, and two sources into two destinations, with no weights give unknown ages and "unavailable transfer origin allocation"; the same transfers with complete weights give known ages and no such gap; a one-to-one transfer still bridges. Red: the first two give known ages and no gap.
- [x] 14.2 In `transfer(_:event:)` bridge automatically only for exactly one outgoing and one incoming movement per currency group. Update the transfer sentence in `docs/remaining-financial-calculations.md`. Check: focused cash retention suites.

## 15. G-analytics-1 Earning period mismatch

- [x] 15.1 Change `refundSurplusIsCreditAndPeriodsCannotBeInvented` in `FinancialEquivalentTests`: two jobs with different periods give `value == nil` and the gap "unmatched earnings periods"; more than 4,096 entries still throw. Red: the call throws.
- [x] 15.2 Return the gap instead of throwing. Update `docs/insights/calculation-rules.md`. Check: focused `FinancialEquivalentTests`.

## 16. G-analytics-2 Nonpositive job earnings

- [x] 16.1 Add tests in `FinancialEquivalentTests`: jobs 600 for 150 hours and -600 for 150 hours give `value == nil` and the gap "nonpositive job earnings"; a zero-income job gives the same gap; the check applies to a foreign-currency job without a rate. Red: the first returns a blended rate.
- [x] 16.2 Check native job signs before conversion and totals. Update `docs/insights/calculation-rules.md`. Check: focused `FinancialEquivalentTests`.

## 17. F507 Negative saving need

- [x] 17.1 Add tests in `FinancialEquivalentTests`: need -50 with pace 0 gives zero periods and credit 50 with no gaps; need 50 with pace 0 keeps "positive saving pace". Red: the first gives the gap "positive saving pace".
- [x] 17.2 Add `credit` to `SavingEquivalent` and handle a negative need before the pace check. Update `docs/insights/calculation-rules.md`. Check: focused `FinancialEquivalentTests`.

## 18. F516 Relative-only tolerance

- [x] 18.1 Add tests: in `BracketedRootSolverTests` a function `x` on `[-1, 2]` with a relative-only tolerance of 1e-8 never succeeds (assert it throws an `AnalyticError`); in `PortfolioReturnTests` a policy with absolute 0 throws `invalidTolerance`, and flows -100 and +100 one year apart with absolute 1e-8 give a conditionally unique root within 1e-8 of 0. Red: the policy test constructs.
- [x] 18.2 Require `tolerance.absolute > 0` in `MoneyWeightedPolicy.init`. Add the relative-only sentence to `docs/numerical-analytics.md`. Check: focused `BracketedRootSolverTests` and `PortfolioReturnTests`.

## 19. G-analytics-4 Population reach reasons

- [x] 19.1 Add tests in `StatisticalComparisonTests`: an unavailable comparison with the gap "unsupported distribution tail" gives that gap; a comparison from another context gives "unmatched calculation context"; a different population contract gives "unmatched population"; a display quantum of 400 on 0.60 to 0.70 of 10000 gives display bounds 6000 to 7200. Red: the first two give "unmatched population".
- [x] 19.2 Split the guard in `PopulationReachEngine.evaluate`. Check: focused `StatisticalComparisonTests`.

## 20. F495 Cutoff for returns

- [x] 20.1 Move the `AnalyticsFixture` cutoff to `day + 90`. Add tests in `PortfolioReturnTests`: a USD time-weighted period ending after the cutoff gives "valuation after cutoff"; USD money-weighted flows -100 on the cutoff and +110 a year later give "cash flow after cutoff"; the same flows in EUR before the cutoff and with a rate keep working; data on the cutoff is accepted. Red: the future USD cases return values.
- [x] 20.2 Check dates in `timeWeighted` and `moneyWeighted` before conversion. Update `docs/remaining-financial-calculations.md` (returns). Check: focused `PortfolioReturnTests` and the full Analytics filter.

## 21. F511 Time-weighted return period limit

- [x] 21.1 Add tests in `PortfolioReturnTests`: 1,500 flowed periods with 2-decimal valuations return a result with the retained policy; a 4,096-period boundary case returns; a terminating two-period product reports no rounding and keeps 0.32. Red: the 1,500-period case throws `outOfRange("rational representation")`.
- [x] 21.2 Quantize the cumulative product to 20 decimals half-even and retain the policy and `wasQuantized` in `TimeWeightedReturn`. Update the TWR paragraph in `docs/remaining-financial-calculations.md` and the sentence in `docs/numerical-analytics.md`. Check: focused `PortfolioReturnTests`.

## 22. F504 Policy errors

- [x] 22.1 Add tests in `PortfolioReturnTests`: bracket lower bound -1 throws `invalidInterval`, 0 iterations and 4,097 iterations throw `invalidIterationLimit`, evaluation error 0 and NaN throw `invalidErrorBound`. Red: all throw `invalidErrorBound`.
- [x] 22.2 Split the guard in `MoneyWeightedPolicy.init`. Check: focused `PortfolioReturnTests`.

## 23. F503 Derivative magnitude bound

- [x] 23.1 Update `uncertainResidualUsesAnAssertedDerivativeBound` to the new name and add: a bound of 0 and a negative bound throw `invalidDerivativeBound`; a negative-first flow pattern with the magnitude bound gives the same estimate as a positive-first pattern. Red: the new API does not exist.
- [x] 23.2 Rename to `derivativeMagnitudeLowerBound`, add `AnalyticError.invalidDerivativeBound`, and update the derivative paragraph in `docs/numerical-analytics.md`. Check: focused `PortfolioReturnTests`.

## 24. F502 Single sign change

- [x] 24.1 Add tests in `PortfolioReturnTests`: flows -100, -50, +160 on days 0, 180, 365 give a conditionally unique outcome; +100, -50, -60 give the same; -100, +230, -132 one year apart stay ambiguous; same-day flows that net to one sign change are accepted. Red: the first two return ambiguous.
- [x] 24.2 Count sign changes of the ordered aggregates in `moneyWeightedOutcome`. Update both docs: `docs/numerical-analytics.md` and `docs/remaining-financial-calculations.md`. Check: focused `PortfolioReturnTests`.

## 25. F518 Residual fallback

- [x] 25.1 Add a test in `PortfolioReturnTests` that tries to reproduce a throw inside the residual helper with an overflowing relative budget and a derivative bound; assert the outcome is `numericalFailure` and not a thrown error. If it cannot be reproduced, record in evidence.md that the path is unreachable through the public boundary and that the test pins the fail-closed outcome.
- [x] 25.2 Wrap the helper call in `do/catch` and return `.numericalFailure` with the original error. Check: focused `PortfolioReturnTests`.

## 26. F505 Coefficient underflow

- [x] 26.1 Add tests in `PortfolioReturnTests`: flows -10000000000000000 and +1 one year apart give `numericalFailure(.coefficientUnderflow)`; flows -1000000, +1000000, -1 where the tiny flow is dropped but both signs remain still solve. Red: the first gives `noSignBracket`.
- [x] 26.2 Check quantized coefficients for both signs and add `AnalyticError.coefficientUnderflow`. Update the normalization paragraph in `docs/numerical-analytics.md`. Check: focused `PortfolioReturnTests`.

## 27. F837 Cutoff for CPI and PPP

- [x] 27.1 Add tests in `PriceAlignmentTests`: a target period ending after the cutoff gives "CPI after cutoff"; a PPP benchmark year after the cutoff year gives "PPP after cutoff"; periods and years on or before the cutoff still work. Red: both return values. The fixture cutoff change is from group 20.
- [x] 27.2 Add the checks in `PriceAlignmentEngine.cpi` and `ppp`. Update the price alignment paragraph in `docs/remaining-financial-calculations.md`. Check: focused `PriceAlignmentTests`.

## 28. F509 CPI frequency

- [x] 28.1 Add tests in `PriceAlignmentTests`: a monthly and an annual observation with equal series give "incompatible CPI"; a base period after the target gives 80 for amount 88 with base 110 and target 100. Update the existing CPI tests to pass a frequency. Red: compile failure on the new parameter.
- [x] 28.2 Add `CPIObservationFrequency` and the `frequency` parameter, store it, and compare it in `cpi`. Update `docs/insights/calculation-rules.md`. Check: focused `PriceAlignmentTests`.

## 29. F508 Statistical contract reasons

- [x] 29.1 Add tests in `StatisticalComparisonTests`: contracts that differ only in geography give "incompatible metric contract: geography"; differing vintage and price basis name vintage; a whitespace-only vintage, cohort, component, price basis and normalization each throw; surrounding whitespace is trimmed and equal. Red: the generic gap and the accepted blanks.
- [x] 29.2 Add `firstDifference`, use `DomainText.label` in the scope and meaning initializers, and name the field in `compare`. Update `docs/insights/calculation-rules.md`. Check: focused `StatisticalComparisonTests`.

## 30. G-analytics-10 Income basis

- [x] 30.1 Add tests in `StatisticalComparisonTests`: an income contract with `notApplicable` throws; a net wealth contract with `net` throws; income with `gross` and consumption with `notApplicable` are accepted. Update fixtures that built another pairing. Red: both invalid pairings construct.
- [x] 30.2 Validate the basis against the metric in `StatisticalMetricContract.init`. Update `docs/insights/calculation-rules.md`. Check: focused `StatisticalComparisonTests`.

## 31. F494 Transform scope

- [x] 31.1 Add tests in `StatisticalComparisonTests`: a transform from an income contract to a net wealth contract throws; a transform between a money contract and a duration contract throws; the existing gross-to-net transform stays valid. Red: both invalid transforms construct.
- [x] 31.2 Require equal metric and unit kind in `StatisticalApprovedTransform.init`. Check: focused `StatisticalComparisonTests`.

## 32. F510 Cash retention and return coverage

- [x] 32.1 Add tests in `CashRetentionTests`: a trashed income event creates no lot while an archived one does; an event dated before the opening anchor is ignored; the window-versus-cutoff, same-day and future-flow cases are the tests of groups 5, 7 and 20 and are listed in evidence.md. The first two pass on the code after group 8; record that no red is expected.

## 33. G-analytics-11 Distribution and equivalent coverage

- [x] 33.1 Add tests in `DistributionTests`: with `sourcePermitsOneSidedBounds` a value below the first threshold gives lower 0 and the first upper rank, and above the last gives the last lower rank and 1; with the default policy both are nil; a value between repeated thresholds gives the threshold band. In `PriceAlignmentTests` add a PPP currency mismatch that throws. In `FinancialEquivalentTests` add mixed-currency earnings with an explicit rate and without a rate (gap). These pass on the unchanged branches; record that no red is expected.

## 34. Closeout

- [x] 34.1 Run the full `swift test --jobs 3 -Xswiftc -warnings-as-errors` and record the counts in evidence.md.
- [x] 34.2 Format changed Swift files with `xcrun swift-format format -i` and run `./tools/lint.sh`; fix findings at the source.
- [x] 34.3 Run `./tools/openspec.sh validate fix-review-analytics --strict --no-interactive`, then read the final diff for placeholder markers, skipped tests and unticked tasks.

## 35. Independent review follow-up

- [x] 35.1 G-analytics-6: add `CapitalGrowthTests.aDepletedScenarioIsNeverComparedAsIfItWereAligned` (a scenario depleted in period 2 against one given one period, in both orders and against itself) and remove the depleted case from the unalignment test. Red: the comparison returned differences with no gap. Make `compare` return no value and the gap "depleted scenario" when either scenario is depleted.
- [x] 35.2 F501: add a credit account with `AccountInclusionPolicy(liquidFunding: true)` to `CashRetentionTests`. Red: the credit unit joined the cash system and gave a deficit and gaps. Require `type != .credit` in the participation predicate.
- [x] 35.3 F499: add `CashRetentionMixedTransfersTests.weightedLegsShareSourceLotsInProportionWhateverTheirIdentifiers` (two sources of different ages, two weighted destinations, five identifier assignments). Red: two assignments gave a different age. Pool the source lots in a canonical order, give each destination its weight share of every lot, and sort legs by identifier bytes.
- [x] 35.4 F498: replace the missing-opening test with `aMissingOpeningIsABalanceFactForAUnitThatHoldsOrOwesCash` and `aUnitWithoutAnOpeningThatOwesCashReportsTheMissingOpening`. Red: a unit that only receives cash, or only owes cash before the window, had no gap. Add the balance-fact gap in `result()`.
- [x] 35.5 F516: assert `nonConverged` in `aRelativeOnlyToleranceCannotLocateARootAtZero`. It passes on unchanged code (pinning test).
- [x] 35.6 Run the full `swift test --jobs 3 -Xswiftc -warnings-as-errors`, `./tools/lint.sh` and strict validation, and record the result in evidence.md.
- [x] 35.7 Closed as not applicable by `fix-review-cross-area` (task 4.2): the branch is merged and published on `main`, so the history rewrite is not done and not allowed. Commit subjects over 72 characters (21f226e, 43950c5), hard-wrapped commit bodies, and the two style commits (0898bdc, d40f2e1) need a history rewrite of this unpushed branch. The rewrite was blocked in this run and is left to the maintainer; the new commits follow the rules.

