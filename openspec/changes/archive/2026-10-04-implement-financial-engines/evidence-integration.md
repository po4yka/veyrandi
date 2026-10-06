> Naming notice (2026-10-06): Product names, paths, and command examples
> below use the current Veyrandi identity. These are normalized historical
> examples, not new command runs. Recorded dates and outcomes are unchanged.
> The original text is retained in `.local-output/veyrandi-rename/originals/`.

# Integration evidence

## Public seams

FinancialEngineRead joins a validated ledger to the common calculation read.
The owner authorized Core algorithm implementation. Tests use only synthetic data.

## Observed TDD

- `swift test --filter FinancialEngineReadTests` with
  `ledgerGenerationMustMatchCapturedRead`: red, one assertion failure because
  revision 1 was accepted against read generation 0. Log:
  `.local-output/financial-read-red.log`.
- Added the generation equality guard. Same command: green, one test.
  Log: `.local-output/financial-read-green.log`.
- `swift test --filter FinancialEngineReadTests.fundingAdapterDerivesCashFromLedgerInsteadOfCallerBalance`:
  red, three assertion failures. Caller balance 999 was retained instead of the
  ledger opening 100, and account/unit arrays were not captured. Log:
  `.local-output/funding-adapter-red.log`.
- The adapter now copies ledger accounts, units, events and derived balances.
  Initial green attempt could not compile concurrent unfinished worker code;
  it is not green evidence. The final combined `./tools/check.sh` run passed this test and all 257 package tests in 69 suites. Log: `.local-output/financial-engines-final-check.log` and final `financial-engines-final-check-2.log`.

Documentation has no executable behavior; TDD is not applicable to prose edits.

## Additional observed slices

All commands below used a stable isolated mirror made from `git archive HEAD`
with the required current Core sources and parent tests overlaid. This prevented
unfinished worker edits from changing the compiler input during a TDD cycle.
The package path was `.local-output/contributions-tdd/veyrandi`.

- `swift test --package-path .local-output/contributions-tdd/veyrandi --filter DailyAllowanceTests`:
  `remainingDaysIncludeTodayAndKeepRepeatingFractionExact` failed four assertions
  for missing days/quantity. Implemented inclusive days and exact 100/3. Same
  command passed. Logs: `.local-output/allowance-red.log` and `allowance-green.log`.
- `swift test --package-path .local-output/contributions-tdd/veyrandi --filter FundingContributionEdgeTests`:
  `completedTargetNeedsNoContributionAfterItsDeadline` failed because an already
  met target was unavailable after its deadline. Resolve zero need before the
  deadline guard. Same test passed. Logs: `contribution-edge-red.log` and
  `contribution-edge-green.log` under `.local-output/`.
- `swift test --package-path .local-output/contributions-tdd/veyrandi --filter FinancialPlanningReadTests`:
  `linkedCoverageNeedsReviewWhenActualIsTrashed` failed one assertion: active
  coverage survived a trashed actual. Add effective owner/actual checks; same
  test passed. Logs: `financial-planning-red.log` and `financial-planning-green.log`.
- `swift test --package-path .local-output/contributions-tdd/veyrandi --filter FinancialForecastIntegrationTests`:
  `forecastUsesAcceptedLedgerCashAndReplacesThePaidStageOnce` failed five
  assertions: supplied 999 displaced the ledger opening 1000 and actual 300 was
  absent. Capture units, events and balances from the ledger. Same test passed:
  future actual 300 + unpaid 600 leave forecast 100; current funding remains 1000.
  Logs: `financial-forecast-red.log` and `financial-forecast-green.log`.
- `swift test --package-path .local-output/contributions-tdd/veyrandi --filter FinancialPlanningReadTests.receivedObligationCannotBeCoveredByAnExpense`:
  failed one expected-error assertion. Added movement-direction validation;
  the complete planning-read suite passed 2 tests. Logs: `planning-direction-red.log`
  and `planning-direction-green.log`.
- `swift test --package-path .local-output/contributions-tdd/veyrandi --filter ForecastTransferCoverageTests`:
  `ownAccountTransferCannotSettleAPayableObligation` failed one expected-error
  assertion. Require one component movement direction; mixed principal is
  ambiguous settlement. Same test passed. Logs: `forecast-direction-red.log` and
  `forecast-direction-green.log`.

Daily deficit/expired-period/before-period cases and linked lifecycle scenarios
are additional regression coverage; they are not claimed as historical red tests.
The first redundant parent contribution prototype was superseded by the worker's
complete implementation and is not used as evidence. Its source/test are absent
from the delivered change.
