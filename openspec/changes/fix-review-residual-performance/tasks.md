# Tasks

## 1. CostBasisHistoryState evaluation cost

- [x] 1.1 Add `CostBasisHistoryScaleTests` with 800 alternating buys and sells for the first-in first-out and the average policy. The test pins retained cost, disposed basis, total gain, the number of open lots and three per-trade gains from the code before the change, and checks that retained cost plus disposed basis equals the acquisition cost. Record the time before the change.
- [x] 1.2 Change the two existing assertions that expect closed lots in the history inventory to the new rule, add the check that the history inventory has only open lots, and observe the red run on the unchanged source: 6 failures.
- [x] 1.3 Reuse untouched lots and skip the average cost outside the average policy in `CostDisposalState.reduce`. Settle the running inventory to open lots without inputs in `CostBasisHistoryState`. Observe green and record the time after the change.

## 2. Card funding validation cost

- [ ] 2.1 Add `CardFundingScaleTests` with a card of 300 purchase links and 100 repayment links. The test pins the card summary, the funding run and the acceptance of one more purchase, all from the code before the change. Record the time before the change and the growth for 800 and 1600 links.
- [ ] 2.2 Index allocations, uses, bindings, units, accounts, reserve targets and reassignments once per read in `FundingReassignmentValidation`, `FundingUseResolution`, `CardFundingIndex`, `CardFundingValidation`, `CardPaymentEvidence` and `CardFundingMutation`. Observe green and record the time after the change and the growth.

## 3. G-x-crash-surface-15 remainder

- [ ] 3.1 Read `categoryMatches`, the budget category lookup and `ContextReportAllocation.validate` at the head. They use indexes already.
- [ ] 3.2 Add `BudgetCategoryScaleTests` and `ReportContextScaleTests` with exact pinned results, and record the growth for doubled input. No source change is needed.

## 4. Verification

- [ ] 4.1 `swift test --jobs 4 -Xswiftc -warnings-as-errors` passes for the whole package.
- [ ] 4.2 `./tools/lint.sh` passes.
- [ ] 4.3 `./tools/openspec.sh validate fix-review-residual-performance --strict --no-interactive` and `./tools/check-specs.sh` pass.
