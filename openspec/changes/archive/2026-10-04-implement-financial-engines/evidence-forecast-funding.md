> Naming notice (2026-10-06): Product names, paths, and command examples
> below use the current Veyrandi identity. These are normalized historical
> examples, not new command runs. Recorded dates and outcomes are unchanged.
> The original text is retained in `.local-output/veyrandi-rename/originals/`.

# Forecast and funding evidence

All fixtures use synthetic records. Tests observe public Core interfaces. No command below proves durable storage or device authorization. Initial empty-input behavior supplied a compiling boundary before each nonempty behavior test; it is not the completed implementation.

## Observed vertical slices

1. `swift test --filter FundingEngineTests`: `signedEligibleBalancesAreNettedBeforeClamping` failed (available 0, expected 70) in `.local-output/funding-red-1.log`; after signed balance reducer, both tests passed in `funding-green-1.log`. An initial AccessRevision fixture compiler error was corrected before this observed assertion red; it is not red evidence.
2. `swift test --filter FundingEngineTests.effectiveUsesReleaseBackingOnce`: failed (assigned 0 instead of 40, unassigned 70 instead of 30) in `funding-red-2.log`; `swift test --filter FundingEngineTests` passed three tests in `funding-green-2.log` after outstanding-use reduction.
3. `swift test --package-path .local-output/forecast-funding-tdd/veyrandi --filter FundingEngineTests.partialProposalShowsShortageWithoutChangingRead`: failed because no proposal existed (`funding-red-3.log`); same isolated package's `--filter FundingEngineTests` passed four tests in `funding-green-3.log`, with 200 suggested and 50 shortage.
4. Same isolated package, `--filter FundingEngineTests.acceptedAssignmentAdvancesOneReadGeneration`: failed unchanged generation and one allocation (`funding-red-4.log`); `--filter FundingEngineTests` passed five tests in `funding-green-4.log` after atomic acceptance validation.

The isolated package is a `git archive HEAD` mirror with owned funding sources/tests copied before each run. It excludes temporary edits from other workers. Final repository gates use the shared checkout.

5. `swift test --package-path .local-output/forecast-funding-tdd/veyrandi --filter FundingContributionTests`: `byDateResidualSuggestionsConserveAllMinorUnits` failed with no suggestions (`funding-red-5.log`); passed after exact quotient and residual allocation (`funding-green-5.log`). Parent then took contribution ownership and extended boundary coverage.
6. Same isolated package, `--filter ForecastRunTests`: `unpaidObligationReplacesAssumptionAndPaidPartUsesActualOnce` failed with zero flows and no final point (`forecast-red-1.log`); passed (`forecast-green-1.log`) after the dated exact merger. Opening 1000, accepted future actual -300 and residual obligation -600 produce 100; linked assumption is replaced.
7. Same isolated package, `--filter ForecastRunTests.unknownAssumptionRetainsBothAmountAndDateGaps`: failed with one gap instead of two (`forecast-red-3.log`); all three forecast tests passed after retaining both gaps (`forecast-green-3.log`).
8. Same isolated package, `--filter FundingEngineBoundaryTests.subminorReportingShortageCannotAcceptPhantomBacking`: expected rejection failed because rounded USD shortage was zero (`funding-red-6.log`); combined 23 tests passed (`funding-green-6.log`) after the exact shortage guard. The display shortage rounds upward; acceptance compares the exact rational basis.
9. Same isolated package, `--filter FundingEngineBoundaryTests.releaseCanReduceAnExistingShortageWithoutInventingBacking`: failed with shortage rejection (`funding-red-7.log`); combined 24 tests passed after non-increasing exact shortage and source-capacity validation (`funding-green-7.log`).
10. Same isolated package, `--filter FundingConsumptionTests`: transfer principal consumption expected rejection failed (`funding-red-8.log`); combined 25 tests passed (`funding-green-8.log`) after requiring one outgoing direction and an eligible payment purpose.
11. Same isolated package, `--filter FundingEngineBoundaryTests.independentSourceShortagesAreSummedOnce`: failed (individual maximum 20, required combined shortage 40) in `funding-red-9.log`; combined 29 tests passed (`funding-green-9.log`) after exact sum of account shortages and max with pool shortage to avoid overlap.

## Regression coverage and process limits

Additional green regression checks cover shared pool/account backing, zero availability with negative net cash, active liquidity eligibility, excluded credit/investment values, protected release and confirmed reassignment, shared actual consumption caps, future actual consumption, deterministic priority and finite pool reserve, source shortage, input permutation, stale read/scope/duplicate rejection, missing opening and FX, original currency paths, same-day netting, floor and deficit, pre-cutoff actual exclusion, and waiver/cancellation while retaining actual payments. These are regression checks added after implementation, not claimed as separate test-first slices.

The first horizon-coverage gap test incorrectly moved both payment and obligation beyond the horizon (`forecast-red-2.log`). It therefore did not establish the intended due-window scenario. The correct fixture was repaired after the coverage guard and passed (`forecast-green-2-corrected.log`); this is green regression evidence only. No correct guard was removed to manufacture red. An initial boundary test compiler error from a throwing filter was corrected before observed regression results; it is not red evidence.

Each currency path has explicit CalculationCoverage. Missing opening-only totals cannot claim known zero. Missing actual coverage makes the affected path unavailable. Native paths do not inherit reporting FX gaps from another denomination. Paths use selected event days plus horizon boundaries; they are sparse end-of-day values. Assumptions and accepted future movements change projections, not current cash backing.

Funding acceptance validates a complete immutable candidate before returning an advanced read generation. Original accepted allocations are retained. New assignments require zero exact shortage; pure release or consumption can reduce an existing shortage without new allocations, and cannot worsen source capacity. Confirmed reassignment links retain source and original amount and consume one old assignment while adding one destination assignment. Adapter storage, authority, and atomic persistence are outside these value algorithms.

Owned source/test formatting and `swiftlint lint --strict --quiet --use-script-input-files` passed. `xcrun swift-format lint --strict` passed on owned files. Parent owns the final shared-checkout gates.

12. Same isolated package, `--filter FundingEngineBoundaryTests.confirmedReleaseDoesNotRequireUnknownOpeningCash`: failed with incomplete-backing rejection (`funding-red-10.log`). A confirmed pure release can now preserve or reduce the same gaps and shortage; it cannot add allocations or reassignments. References, protected release and minimum reserves still validate. `swift test --package-path .local-output/forecast-funding-tdd/veyrandi -Xswiftc -warnings-as-errors --filter 'FundingEngine|FundingConsumption|FundingAcceptedUse|FundingContribution|ForecastRun'` passed 31 tests in 7 suites (`forecast-funding-final-2.log`). The mirror copies the latest shared ForecastRunState, including the parent's separate direction fix; the parent records its red/green evidence.

Final owned-file SwiftLint and swift-format checks passed after this release slice. All forecast/funding production methods contain executable rules. The worker has frozen these files for the parent's combined validation and publication.
