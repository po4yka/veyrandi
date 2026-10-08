# Tasks

## 1. CostBasisHistoryState evaluation cost

- [x] 1.1 Add `CostBasisHistoryScaleTests` with 800 alternating buys and sells for the first-in first-out and the average policy. The test pins retained cost, disposed basis, total gain, the number of open lots and three per-trade gains from the code before the change, and checks that retained cost plus disposed basis equals the acquisition cost. Record the time before the change.
- [x] 1.2 Change the two existing assertions that expect closed lots in the history inventory to the new rule, add the check that the history inventory has only open lots, and observe the red run on the unchanged source: 6 failures.
- [x] 1.3 Reuse untouched lots and skip the average cost outside the average policy in `CostDisposalState.reduce`. Settle the running inventory to open lots without inputs in `CostBasisHistoryState`. Observe green and record the time after the change.

## 2. Card funding validation cost

- [x] 2.1 Add `CardFundingScaleTests` with a card of 300 purchase links and 100 repayment links. The test pins the card summary, the funding run and the acceptance of one more purchase, all from the code before the change. Record the time before the change and the growth for 800 and 1600 links.
- [x] 2.2 Index allocations, uses, bindings, units, accounts, reserve targets and reassignments once per read in `FundingReassignmentValidation`, `FundingUseResolution`, `CardFundingIndex`, `CardFundingValidation`, `CardPaymentEvidence` and `CardFundingMutation`. Observe green and record the time after the change and the growth.

## 3. G-x-crash-surface-15 remainder

- [x] 3.1 Read `categoryMatches`, the budget category lookup and `ContextReportAllocation.validate` at the head. They use indexes already.
- [x] 3.2 Add `BudgetCategoryScaleTests` and `ReportContextScaleTests` with exact pinned results, and record the growth for doubled input. No source change is needed.

## 4. Verification

- [x] 4.1 `swift test --jobs 4 -Xswiftc -warnings-as-errors` passes for the whole package.
- [x] 4.2 `./tools/lint.sh` passes.
- [x] 4.3 `./tools/openspec.sh validate fix-review-residual-performance --strict --no-interactive` and `./tools/check-specs.sh` pass.

## 5. Review corrections

- [x] 5.1 Reword the scale test comments, design.md and evidence.md: the time limit only catches a hang, the tests pin results, and the history cost is linear in the open lots per disposal.
- [x] 5.2 Document the unique account and unit ID precondition of `CardRepaymentLookup`.
- [ ] 5.3 Merge `origin/main` into the branch, resolve the conflicts in `FundingUseResolution.swift` and `CardPaymentEvidence.swift` so that the main-side removal of the liquid-funding type check stays with the new lookup, and rerun the full tests, lint and the scale tests.
