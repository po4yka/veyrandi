# Proposal

## Why

The first review fix wave removed most per-item linear scans, and three performance items stay open in cluster "performance". The cost basis history rebuilds an inventory of every lot ever bought for each disposal, which takes about 4 to 6 seconds in a debug build for 800 trades. Card funding validation scans the allocations, units, accounts and targets once per link, so 1600 links take about 5.6 seconds and the time quadruples when the links double. The third item, the quadratic category, budget and context-share lookups of finding G-x-crash-surface-15, must be confirmed against the current code.

## What Changes

- CostBasisHistoryState (F282 remainder): the running inventory keeps only lots with remaining quantity and carries no input list, and a disposal copies only the lots it touches. A closed lot leaves the history inventory, so the final `CostBasisHistory.inventory` lists only lots with remaining quantity. The history context already captures every input record. The disposal result of a trade still lists the lot that the trade closed, with remaining quantity zero.
- Card funding (F341 remainder): `FundingReassignmentValidation`, `FundingUseResolution`, `CardFundingIndex`, `CardFundingValidation`, `CardPaymentEvidence` and `CardFundingMutation` look up allocations, uses, bindings, units, accounts and reserve targets in dictionaries built once per read instead of scanning the record arrays per link.
- G-x-crash-surface-15 remainder: `categoryMatches`, the budget category lookup and `ContextReportAllocation.validate` already use sets and dictionaries built once per read at the current head. This change adds tests that pin their results on a large realistic input and bound their cost. It makes no source change for them.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `capital-life-models`: ADDED requirements for a bounded cost history evaluation and bounded context report validation.
- `planning-models`: ADDED requirements for bounded card funding validation and bounded budget category selection.

## Impact

`CostBasisHistoryState.swift`, `CostDisposalState.swift`, `FundingReassignmentValidation.swift`, `FundingUseResolution.swift`, `CardFundingValidation.swift`, `CardFundingEngine.swift`, `CardPaymentEvidence.swift`, and new scale tests. Two existing assertions change because a closed lot no longer stays in the history inventory (`recordOrderDoesNotChangeTheResult` and `sellDrawsFromTheSameDayBuyWhateverTheIDs`). No production dependency, no schema, no migration path and no compatibility shim. The break is the history inventory content: a consumer that read zero-quantity lots from `CostBasisHistory.inventory` must now read the lot from the disposal result.
