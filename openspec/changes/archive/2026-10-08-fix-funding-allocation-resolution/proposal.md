# Proposal

## Why

`CardFundingRequestTests.manyLinksAreAcceptedAndSummarizedInOneRun` (2000 card links over 2001 events) takes about 2.2 seconds alone and about 14.6 seconds inside the parallel package run in a debug build. After the `CardFundingIndex` change (fix-review-planning-budget-card, F341), a Time Profiler trace puts one third of the test in `FundingBackingState.resolveAllocations`. The cost grows linearly with the links, so it is not a quadratic scan. It is exact decimal and rational arithmetic that the evaluation repeats for every allocation.

## What Changes

- `FundingBackingState.resolveAllocations` computes the remainder of each allocation once. It reuses the remainder of the recorded uses when the effective uses are the same list, and computes a second remainder only when a consumption is dated after the cutoff.
- The evaluation adds each reserve to an exact total for its currency and source, and converts and draws each total once. It no longer converts each reserve to the reporting currency, adds it to the assigned amount and subtracts it from its source one by one. The reporting factor of each currency is selected once per evaluation.
- `FundingAllocation.remaining(after:)` returns the assignment without a subtraction when the uses consume nothing.
- A characterization test pins every public value of a funding run for mixed currencies, sources, gaps and uses. It was green on the code before the change and stays green after it.

The results, gaps and errors of a funding evaluation do not change. The 2000-link test keeps its link count.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None. The `planning-models` requirement "Bounded card funding validation" already requires linear cost and equal results. This change lowers a constant factor and changes no requirement, so `.openspec.yaml` sets `skip_specs: true`.

## Impact

`Sources/VeyrandiCore/Domain/Planning/FundingBackingState.swift`, `Sources/VeyrandiCore/Domain/Planning/Funding.swift`, and a new test in `Tests/VeyrandiCoreTests/Planning/FundingEngineTests.swift`. No public API, schema, dependency, migration or compatibility change.
