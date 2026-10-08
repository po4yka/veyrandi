# Design

## Context

See proposal.md for the motivation. Times come from a debug build. Profiles come from `xcrun xctrace record --template 'Time Profiler'` on the single test, with the sample counts read from the exported time-profile table. One sample is about 1 ms.

The test calls `FundingEngine.evaluate` three times: in `CardFundingEngine.accept` for the current read, in `FundingEngine.accept` for the candidate read, and in `CardFundingEngine.summary`. It has 2002 effective allocations. One source allocation has 2000 reassigned uses, and 2001 destination allocations have no uses.

Before the change, `resolveAllocations` did this for each allocation in each evaluation:

- `remaining(after:)` on the recorded uses, only to validate them. The result was discarded.
- `remaining(after:)` again on the effective uses: the same validation, the same sum and a second subtraction. An allocation without uses still paid a full decimal subtraction of zero, which `ExactDecimal` does through text conversion.
- `reserve`: one conversion of the remainder to a rational, one rational addition to the assigned amount, and for an account unit source a second conversion and one rational subtraction from the source capacity.

## Goals / Non-Goals

**Goals:** remove the repeated work per allocation in `resolveAllocations` and keep every result, gap and error equal.

**Non-Goals:** the text-based arithmetic of `ExactDecimal`, the three evaluations per card request, and the other hot spots of the test (see Risks).

## Decisions

### One remainder per allocation

The effective uses come from `FundingUseResolution.effective`, which filters `read.records.uses` in order. It keeps a use only if it has financial effect and is not a consumption dated after the cutoff. For one allocation, the effective list is therefore the list of its recorded uses with financial effect, less those consumptions. When the two counts are equal, the lists are equal, and `remaining(after:)` of the recorded uses (which ignores uses without effect) is the effective remainder. The evaluation computes the second remainder only when the counts differ.

Alternative rejected: a new method on `FundingAllocation` that validates the recorded uses and returns both remainders in one pass. It duplicates the validation of `remaining(after:)` and saves only the rare case of a consumption after the cutoff.

### Reserve totals per currency and source

The evaluation still checks each reserve in allocation order: the missing reporting rate, the source unit, the source currency, and the missing source balance. So the gaps and the first validation error stay the same. Only an arithmetic overflow of a total now surfaces after the loop. A rational overflows at 4096 digits, and validated decimals cannot reach that. It then adds the remainder to an exact rational total keyed by currency and source. After the loop, each total is converted once with the reporting factor of its currency and drawn once from its source.

Exact rational arithmetic is associative and distributive, and a rational is stored reduced. So the sum of `amount × factor` equals `(sum of amounts) × factor` exactly, and the iteration order of the totals does not change the result. A reserve whose source has no balance still counts in the assigned amount, as before, and draws from nothing. A reserve without a reporting rate counts nowhere, as before.

The factor of a currency is `converted(1)` and is cached for the evaluation. `ExchangeSelection.select` runs once per currency instead of once per reserve. It runs at the first reserve of that currency, as before, so an error from it surfaces at the same allocation.

Alternative rejected: totals as `Money`. A decimal sum can fail with a precision loss where the rational sum cannot, and `Money` arithmetic is not cheaper.

### Zero consumption

`FundingAllocation.remaining(after:)` returns `assignment.money` when the consumed total is zero. That is the same value without the decimal subtraction, which most destination allocations of a card paid.

### Characterization test

`FundingEngineTests.mixedAllocationsKeepTheirExactRun` builds 119 effective allocations with hand-worked results. The input has USD, EUR with a rate and RUB without one. The sources are the pool, cash, euro, an excluded card and a unit without a balance. The uses are released, reassigned, protected and consumed. One use and one allocation are trashed, and one consumption is after the cutoff. The test pins every public value of `FundingRun` and, through `@testable import`, the source capacities and the exact unassigned amount. `reserveSourceChecksKeepTheirOrder` pins the order of the reserve checks. Two mutations of the new code fail the first test: reusing the recorded remainder always, and adding the totals without the factor.

## Risks / Trade-offs

- [The count shortcut depends on the order and filter of `FundingUseResolution.effective`] → The comment at the shortcut states the dependency, and the characterization test has a consumption after the cutoff that fails the test if the shortcut is wrong.
- [The test is still about 1.8 seconds alone] → After the change, `resolveAllocations` is about 18 percent of it. The largest parts are now `CardFundingValidation.coverage` (about 30 percent) and `CardFundingValidation.context` in `CardFundingEngine.summary` (about 29 percent). Almost all of `context` is `FinancialCalculationContext.capturing`. Both are outside this change.

## Migration Plan

None. The app is unpublished. Rollback is reverting the commit.
