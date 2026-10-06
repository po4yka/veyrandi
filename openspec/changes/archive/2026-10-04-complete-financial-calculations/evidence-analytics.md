> Naming notice (2026-10-06): Product names, paths, and command examples
> below use the current Veyrandi identity. These are normalized historical
> examples, not new command runs. Recorded dates and outcomes are unchanged.
> The original text is retained in `.local-output/veyrandi-rename/originals/`.

# Analytics, statistical records, evidence and cash retention evidence

The parent validated this change before behavior edits. This worker owns new
Analytics return/growth/equivalent/price/distribution/comparison/population/cash
retention code, `Integration/EvidenceMatching*.swift`, the direct current-schema
change in `Integration/StatisticsRecords.swift`, and corresponding new tests.
No Git, app UI, persistence or provider action was performed by this worker.
Others share the checkout; existing files outside this ownership were preserved.

## Stable test lane

The mirror is `.local-output/analytics-tdd/veyrandi`, created with:

```sh
mkdir -p .local-output/analytics-tdd/veyrandi
git archive HEAD | tar -x -C .local-output/analytics-tdd/veyrandi
```

Overlay owned source/tests and the parent-provided
`Calculation/{FinancialCalculationContext,ExchangeSelection,FinancialInputCapture}.swift`
with `shutil.copy2`. Do not overlay concurrent worker implementations. Every
focused test command uses:

```sh
swift test --package-path .local-output/analytics-tdd/veyrandi -Xswiftc -warnings-as-errors --filter '<filter>'
```

The table names the exact filter, log in `.local-output/analytics-tdd/`, observed
runtime red, and subsequent green. Compiler failures are process diagnostics and
are not red evidence. No correct guard was removed to create historical red.

| Public scenario | Red filter and log | Observed red | Green filter and log |
| --- | --- | --- | --- |
| TWR external contribution | `PortfolioReturnTests`, `twr-red.log` | 100→110 plus90 then200→240 gave naive1.40, not0.32; one factor, not two | `CapitalGrowthTests\|PriceAlignmentTests\|PortfolioReturnTests\|FinancialEquivalentTests`, `price-growth-red.log`: TWR passes while next slices are red |
| CPI target/base | same four-suite filter, `price-growth-red.log` | 80 remained80 instead of88 | five-suite filter below, `analytics-vertical-green.log` |
| Real versus nominal growth | same four-suite filter, `price-growth-red.log` | real capital110 instead of100 | five-suite filter, `analytics-vertical-green.log` |
| MWR uncertain residual with asserted derivative | `PortfolioReturnTests`, `mwr-red-compiled.log` | conventional root at0.1 reported numerical failure | five-suite filter, `analytics-vertical-green.log` |
| Empirical tied mass | `DistributionTests`, `distribution-red.log` | equal share0 instead of0.50 | five-suite filter, `analytics-vertical-green.log` |
| Outward population count | `StatisticalComparisonTests`, `population-red.log` | upper display2 instead of3 for2.5 exact | `StatisticalComparisonTests\|EvidenceMatchingTests`, `compatibility-red-population-evidence-green.log`: population passes |
| Metric and unit contract | two-suite filter, `compatibility-red-population-evidence-green.log` | income accepted an hour unit | seven-suite filter, `analytics-all-green.log` |
| Explicit different evidence decision | `EvidenceMatchingTests`, `evidence-red.log` | fingerprint still proposed a candidate | two-suite filter, `compatibility-red-population-evidence-green.log`: evidence passes |
| Saving equivalent with explicit FX | `FinancialEquivalentTests`, `equivalent-fx-red.log` | valid USD need/EUR pace with selected1.2 raised currencyMismatch | `FinancialEquivalentTests`, `equivalent-fx-green.log`, five tests pass |
| Saved band retains endpoints | `StatisticalComparisonTests`, `saved-band-red.log` | band accepted a point money value with no endpoints | two-suite filter, `stat-records-evidence-green.log`, ten tests pass |
| Saved typed asset is scoped | `StatisticalComparisonTests`, `saved-scope-red.log` | foreign-space asset reference was accepted | eight-suite filter, `all-owned-final.log`,37 tests pass |
| Cash receipt seven-day age | `CashRetentionTests`, `retention-red-compiled.log` | weighted age was missing | `CashRetentionTests`, `retention-transfer-red-receipt-green.log`: seven-day receipt passes |
| Transfer preserves age | same filter, `retention-transfer-red-receipt-green.log` | age unavailable, transfer counted as a second consumption, origin gaps | `CashRetentionTests`, `retention-transfer-green.log`, two tests pass |

The five-suite filter is:
`DistributionTests|PortfolioReturnTests|CapitalGrowthTests|PriceAlignmentTests|FinancialEquivalentTests`.
The seven-suite filter adds `StatisticalComparisonTests|EvidenceMatchingTests`.
The eight-suite filter adds `CashRetentionTests`.

The first multi-job test attempt was blocked by a missing `try` during TWR
refactoring. Weighted earning aggregation was corrected before a compiling rerun;
that first multi-job slice has no historical runtime red and is a process gap.
Its independent 100/10-hour plus900/30-hour example passes with four hours for a
cost of100. The later saving-FX slice has its own real runtime red/green above.

Other temporary missing `try` and immutable-result compiler errors were fixed
before repeating the affected command. They are not recorded as red evidence.
The mixed FX retention test first needed an inner `try` correction. Its later
passing regression is not claimed to be a historical red.

## Regression coverage

- TWR missing valuation, mismatched external-flow boundary and exact factors.
- MWR nonconventional signs, no bracket with retained endpoint evidence, uncertain
  evaluation without derivative assertion, same-date aggregation and ACT/365 Fixed.
- Growth beginning/end contributions, exact fee3.2/tax3.36/terminal313.44, empty
  path and unfinanced withdrawal rejection.
- Equivalent common-period mixed jobs, missing hours with known income periods,
  refund credit, missing/nonpositive pace, retained period, repeating10/3 ratio,
  explicit foreign exchange and mismatched period rejection.
- CPI incompatible series and zero index; purpose-specific PPP40 for local80 at
  factor2, with wrong-purpose unavailability.
- Empirical weights, strict ties, negative wealth, sum of shares1, negative and
  zero-total weights; threshold bands, repeated values, no interpolation or tails.
- Statistical gross household versus net adult incompatibility, explicit approved
  factor, source-retained outward population bounds and monetary unit validation.
- Typed saved interval, point/band validation, optional publication instant and
  embedded asset scope. Existing `ServiceOutcomeTests` and `AnalysisScopeTests`
  are included in the final focused lane for changed record call sites.
- Stable identity observation history, distinct-identity fingerprint candidates,
  decisions, correction, trash, revision capture and candidate-cap failure.
- FIFO receipt100 at day 0, receipt50 at day 5, consume120 at day 7 yields37/6 days and
  leaves30. Another unit's receipt cannot fund spending without a transfer.
  Unknown opening, unmatched spending, separate deficit, stale read and event
  ceiling remain explicit.
- USD→USD and USD→EUR accepted transfers retain a seven-day age. Mixed USD/EUR
  sources into GBP report unknown allocation unless complete reviewed weights
  are supplied; those weights yield exact5.5 days and no origin gap.

## Final worker checks

Owned selected paths were formatted with `xcrun swift-format format --in-place`.
`swiftlint lint --strict --quiet --no-cache <owned paths>` and
`xcrun swift-format lint --strict <owned paths>` pass. Formatter/linter conflicts
were fixed with smaller declarations and named values, without suppression.
Final combined focused results and selected-path counts are appended after the
last observed run. Parent runs repository, semantic, app and Simulator gates.
TDD is applicable to these pure public behavior boundaries. Formula documentation
is checked with the change's strict OpenSpec and repository documentation gates.

Final observed command:

```sh
swift test --package-path .local-output/analytics-tdd/veyrandi -Xswiftc -warnings-as-errors --filter 'StatisticalComparisonTests|EvidenceMatchingTests|PortfolioReturnTests|CapitalGrowthTests|DistributionTests|PriceAlignmentTests|FinancialEquivalentTests|CashRetentionTests|CashRetentionMixedTransfersTests|ServiceOutcomeTests|AnalysisScopeTests'
```

Exit 0: 49 tests in 11 suites pass. Log:
`.local-output/analytics-tdd/final-focused.log`. This includes 38 new tests across 9
new suites and 11 existing related integration tests across 2 suites. Parameterized
transfer tests exercise both currencies and both allocation policies.

Final formatting and syntax lint: exit 0 for each command over 32 selected Swift
paths (20 source paths and 12 Analytics test paths, including 2 unchanged baseline
test files). Log: `.local-output/analytics-tdd/owned-final-checks.log`. No warnings,
suppressed metrics, focused/skipped test annotations or placeholder branches.
No required worker-owned check remains. Repository-wide and Simulator acceptance
belongs to the parent and is not inferred from this focused package pass.
