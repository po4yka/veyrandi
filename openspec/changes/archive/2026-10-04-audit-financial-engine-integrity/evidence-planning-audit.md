# Planning audit evidence

Audit baseline: `0fc780f..3f69424`, with current financial specifications and
approved product, domain and data contracts. Scope includes recurrence,
obligations, forecasts, received cash funding, card reserves, budgets, plans,
deposit exposure, subscriptions, discovery, goals and contribution policies.

## Standards axis

No separate confirmed standards defect was found in this scope. Review checked
module boundaries, checked arithmetic, retained read identities, lifecycle
handling, deterministic ordering, missing inputs and public failure paths.
Repository gates remain the parent's completion checks.

## Specification axis

Six confirmed defects were reproduced and corrected:

1. **P1: Future budget expense.** An earlier bank booking date allowed a future
   financial actual to consume today's budget. The financial cutoff now applies
   before selection by the requested date role.
2. **P1: Future obligation payment.** Current calendar status counted coverage
   from future actuals. Global actual and obligation claim caps now validate
   before the current paid-coverage filter. Future payments count on their own
   financial date. Future overcoverage still fails today.
3. **P1: Future allocation overuse.** A future consumption of 400 could reference
   an allocation of 300 and pass today, then fail tomorrow. All accepted uses now
   validate the allocation cap before current outstanding funding is projected.
4. **P2: Future forecast exchange observation.** Forecast reads accepted market
   rates after their cutoff. Construction now rejects those invalid observations.
5. **P2: Inverted plan comparison range.** Endpoint-wise subtraction could return
   low 50 and high -100. Conservative difference bounds now use left low minus
   right high, and left high minus right low. Target remains target difference.
6. **P1: Market rate changed accepted deposit settlement.** A foreign return used
   current market FX to check its native accepted principal, so a rate change
   invalidated a valid settlement. Native settlement uses the linked actual
   event's accepted direct or inverse observation. Reporting conversion stays
   separate. Missing accepted native conversion remains a gap.

## Observed TDD

All commands ran in the shared checkout with an isolated Swift scratch directory.
No production code was changed before each recorded runtime red.

The first attempt to compile budget/calendar tests was blocked by a concurrent
test's invalid `FinancialCalculationContext` initializer argument. This was a
compile failure, not TDD red. The concurrent test was corrected before retry.

| Command and local log | Observed result |
| --- | --- |
| `swift test --scratch-path .local-output/planning-audit-build --filter 'RemainingBudgetSelectionTests\|FinancialLinkedLifecycleTests'`, `planning-audit-red.log` | Runtime red: 8 tests, 2 suites; future budget and calendar assertions failed with 4 issues |
| `swift test --scratch-path .local-output/planning-audit-build --filter 'RemainingBudgetSelectionTests\|FinancialLinkedLifecycleTests\|FundingConsumptionTests'`, `planning-audit-second-red.log` | Budget/calendar green; allocation test runtime red: expected funding-use error was absent |
| `swift test --scratch-path .local-output/planning-audit-build --filter 'ForecastRunBoundaryTests\|FundingConsumptionTests'`, `planning-audit-third-red.log` | Runtime red: future forecast rate and future allocation excess were accepted |
| `swift test --scratch-path .local-output/planning-audit-build --filter 'RemainingBudgetSelectionTests\|FinancialLinkedLifecycleTests\|ForecastRunBoundaryTests\|FundingConsumptionTests\|FundingAcceptedUseTests'`, `planning-audit-green.log` | 21 tests in 5 suites passed |
| `swift test --scratch-path .local-output/planning-audit-build --filter RemainingPlanComparisonTests`, `planning-comparison-red.log` | Runtime red: conservative low/high expectations failed |
| `swift test --scratch-path .local-output/planning-audit-build --filter RemainingDepositTests`, `planning-deposit-red.log` | Runtime red: valid foreign settlement threw `invalidValue("deposit settlement evidence")` |
| `swift test --scratch-path .local-output/planning-audit-build --filter 'Remaining\|Funding\|Forecast\|ObligationCalendar\|FinancialLinkedLifecycle\|Card'`, `planning-audit-full-green.log` | 121 tests in 32 suites passed after all six fixes |
| `swift test --scratch-path .local-output/planning-audit-build --filter RemainingDepositTests`, `planning-deposit-boundaries-green.log` | 4 tests in 1 suite passed; added inverse accepted observation and missing accepted evidence boundaries |

The focused lane includes existing calendar phase and DST checks, future actual
replacement, funding shortages, negative cash, contribution residuals, protected
release, card payment conversion and aggregate posting caps, budget rollover,
plan hierarchy, tax dependencies, deposit allocation, subscription discovery and
goal progress. It supports remediation evidence and does not replace full gates.

`./tools/openspec.sh validate audit-financial-engine-integrity --strict` passed
before the relevant production changes. `git diff --check` passed after fixes.
Owned Swift files were formatted with `xcrun swift-format format --in-place`.

## Regression names

- `futureFinancialActualIsExcludedFromBankDateBudget`
- `futureActualDoesNotSettleTodayButStillValidatesGlobalCoverage`
- `futureConsumptionCannotExceedItsAllocation`
- `futureMarketRateCannotEnterForecastRead`
- `comparisonDifferencePreservesConservativeRangeBounds`
- `foreignSettlementUsesAcceptedEvidenceBeforeMarketValuation`

No UI, persistence, network, production dependency or migration change was made.

## Independent review follow-up: accepted conversion date

Independent review found that the deposit correction still selected accepted
event observations through the reporting cutoff. A newer inverse observation
after the actual date could replace the original direct basis when the cutoff
advanced. The conversion query now uses the actual financial date.

The existing foreign-settlement regression is parameterized with the actual
cutoff and a cutoff two days later. It retains direct EUR/USD 0.5 on the event
date and inverse USD/EUR 1 on the following day. Both cutoffs must preserve
native returned 100 USD and remaining exposure 200 USD. A post-event-only
observation must produce a missing accepted-conversion gap.

Before the change, `swift test --scratch-path .local-output/planning-audit-build
--filter RemainingDepositTests` observed runtime red in the advanced-cutoff case:
`invalidValue("deposit settlement evidence")`. The log is
`.local-output/planning-deposit-date-red.log`. The new scenario was added to the
planning delta and `./tools/openspec.sh validate audit-financial-engine-integrity
--strict` passed before the production correction.

After the correction, the same command passed 4 tests in 1 suite, including both
cutoff cases, direct/inverse evidence and post-event-only missing evidence. The
log is `.local-output/planning-deposit-date-green.log`.

## Card evidence date sibling

The same date-selection issue existed in card payment validation, reserve
conversion and native coverage when they read multiple observations from the
actual event. These event observations now use the actual financial date.
A separate explicit reviewed request conversion remains a single frozen basis
with its existing request-date eligibility. Funding consumption's explicit
accepted-use basis was not changed.

`laterInverseObservationCannotExpandHistoricalCardCoverage` constructs a 40 EUR
card expense posted as 20 USD at accepted EUR/USD 0.5. A later USD/EUR 1
observation must not allow a reserve claim of 30 USD. Before the correction,
`swift test --scratch-path .local-output/planning-audit-build --filter
CardFundingBoundaryTests` ran 6 tests in 1 suite and failed because acceptance
returned a read instead of throwing the native coverage-cap error. The log is
`.local-output/planning-card-date-red.log`. The card scenario passed strict
OpenSpec validation before production correction.

After correction, `swift test --scratch-path .local-output/planning-audit-build
--filter 'Card|FundingConversion|RemainingDeposit'` passed 18 tests in 4 suites,
including bank posting quantization, explicit request conversion, historical
event evidence and missing accepted deposit evidence. The log is
`.local-output/planning-accepted-date-green.log`. Owned files were formatted and
`git diff --check` passed.
