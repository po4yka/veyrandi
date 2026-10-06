> Naming notice (2026-10-06): Product names, paths, and command examples
> below use the current Veyrandi identity. These are normalized historical
> examples, not new command runs. Recorded dates and outcomes are unchanged.
> The original text is retained in `.local-output/veyrandi-rename/originals/`.

# Planning implementation evidence

## Boundary and isolation

Task group 3 implements pure public Core calculations for budgets, plan estimates,
actuals, completion, comparison, goals and subscriptions. No UI, persistence, sync,
network service, migration, dependency or automatic posting changed in this slice.
Swift Testing uses isolated synthetic financial records.

A scratch package with the repository basename was created from `git archive HEAD`
at task baseline `f2a2124`, under `.local-output/planning-calculations/veyrandi`.
`/tmp/overlay_planning.py` copies only this worker's Planning files and Remaining
tests, plus the parent's three shared calculation context/capture/rate files.
Other workers' unfinished source changes were excluded from focused TDD.
The parent must run combined acceptance on the actual checkout.

## Observed test-driven slices

Each row below had a compiling public-boundary assertion failure, then passed after
implementation. Compiler errors during setup were corrected first and do not count
as red evidence. No production guard was removed to create a failure.

The observed command for each row was:

```sh
swift test --package-path .local-output/planning-calculations/veyrandi \
  --filter <test-or-suite> -Xswiftc -warnings-as-errors
```

Output was retained under `.local-output/planning-calculations/` with the named
`<stem>-red.log` and `<stem>-green.log` files. This directory is local evidence,
not a shipped product artifact.

| Test boundary | Log stem | Observed behavior |
| --- | --- | --- |
| RemainingPlanningTests | budget | Positive-only carry does not propagate a deficit |
| RemainingPlanTests/quantityAndSeparateDelivery | plan-cost | Two 100 items plus 20 delivery produce 220 |
| RemainingPlanTests/depositRetentionNeedsActualEvidence | plan-actual | A planned deposit does not invent an actual payment |
| RemainingGoalTests/goalUsesCapturedFundingTarget | goal | A same-ID target with altered amount cannot replace captured input |
| RemainingSubscriptionTests/trialHasZeroCurrentNormalizedServiceCost | subscription | Current trial access has zero normalized cost |
| RemainingDiscoveryTests | discovery | Even observed prices have an exact median |
| RemainingPlanComparisonTests | comparison | Aligned included cost kinds determine comparison |
| RemainingPlanCompletionTests/optionalStageDoesNotBlockExplicitFulfilment | completion | An explicitly optional stage does not block fulfillment |
| RemainingSubscriptionTests/subscriptionGlobalActualSharesCannotExceedCharge | subscription-cap | Shared subscription actual links cannot exceed a source charge |
| RemainingCoverageTests | coverage | Missing selected dates and rates withhold dependent claims |
| RemainingBudgetRegressionTests/cashAssignmentUsesOutstandingWithoutSecondConsumption | cash-budget | Assignment 300 with use 100 leaves 200, without subtracting expense twice |
| RemainingPlanRegressionTests/includedRefundableChildReclassifiesWithoutAddingCash | included-deposit | Included deposit 30 reclassifies parent 100 into consumed 70/exposure 30 |
| RemainingPlanRegressionTests/dependentTaxBasesAreIndependentOfInputOrder | tax-order | Chained explicit tax bases produce the same result in another order |
| RemainingBudgetRegressionTests/distantDailyWindowSeeksWithoutConsumingOutputLimit | period-seek | A distant date window does not exhaust skipped historical slots |
| RemainingDepositTests/partialDepositAllocationRetainsOnlyItsExposure | partial-deposit | An allocated share 150 of payment 600 has exposure 150 |
| RemainingPlanRegressionTests/cancellationRemovesIntentCashButRetainsHistoricalEstimate | cancellation | Cancellation preserves paid history and removes only unspent intent |
| RemainingPlanComparisonTests/differingExchangePolicyCannotCombinePlans | policy-merge | Equal-rate contexts with different freshness policies cannot combine |
| RemainingBudgetSelectionTests | budget-selection | Exclusion-only rules preserve default inclusion; ancestor category matches a split once |

The test assertions are in `Tests/VeyrandiCoreTests/Planning/Remaining`. Initial green for
included-deposit was interrupted by an unintended scratch-only source overlay;
that source was removed from the scratch package, and the test passed in the final
regression run. This interruption is not a product failure or a separate green claim.

## Regression coverage

Additional public tests cover month-end and leap anchoring, week cycles and limits,
signed rollover and retained closed divergence, excluded/review rules, expense 100
plus confirmed refund 20 producing spending 80 and remaining 70, selected exclusive
variants, empty known zero versus unknown estimates, global plan allocation caps,
independent fulfillment, cancellation within a descendant plan, partial deposits,
future returns, multiple deposit payments and allocated settlement, dispute as a
subset, shared target progress 300/500 with need 200, overfunding, zero target ratios,
annual scheduled 120 versus normalized 10 versus no invented actual, access unions
and retained discovery dismissal. Descendant, deposit and these boundary checks are
regression evidence; no earlier red is claimed for each added assertion.

## Final focused validation

Observed in the actual checkout:

```sh
xcrun swift-format format --in-place $(cat .local-output/planning-calculations/owned-files.txt)
swiftlint lint --strict --quiet $(cat .local-output/planning-calculations/owned-files.txt)
```

Strict owned lint passed with no output after formatting. The final scratch-package
command uses `--filter Remaining -Xswiftc -warnings-as-errors`; its output is retained
in `final-regression.log`. The final run passed 38 tests in 13 suites on 2026-10-04. Combined verification is
owned by the parent. The focused package pass proves the public rules
and compilation in isolation; it does not replace the repository, semantic, unsigned
build or complete Simulator gates required for final acceptance.

Formula details, source bounds and unknown-value behavior are recorded in
`planning-formulas.md`. Documentation uses checks and review; executable TDD applies
to the calculation boundaries, not Markdown text.
