# Evidence

TDD applies to every item. The three items are performance work, so the first test of each item pins the current results on a realistic input and stays green through the optimization. A wall-clock bound is not asserted. Each scale test carries the `.timeLimit(.minutes(1))` trait, which only catches a hang: the code before the change also passes it, so the pinned results prove equivalence and the recorded growth is the only evidence for the cost. Times come from a debug build with the tests of one run in parallel.

| item | test | command | red | green |
| --- | --- | --- | --- | --- |
| CostBasisHistoryState | CostBasisHistoryScaleTests.historyOfManyTradesKeepsItsExactResults, 2 cases (fifo and average, 800 alternating trades) | swift test --jobs 4 -Xswiftc -warnings-as-errors --filter CostBasisHistoryScaleTests | pins recorded from the unchanged code and green there: fifo retained 45050, disposed 75150, gain 64250, 100 open lots; average retained 42020, disposed 78180, gain 61220. Time before: fifo 4.3, 5.3 and 5.8 s, average 6.1 and 6.5 s per evaluation | green after the change with the same pins. Time after: fifo 0.55 and 0.60 s, average 1.61 and 1.67 s |
| CostBasisHistoryState | the new check that the history inventory has only open lots, plus the changed assertions in CostBasisHistoryValidationTests.recordOrderDoesNotChangeTheResult and sellDrawsFromTheSameDayBuyWhateverTheIDs | swift test --jobs 4 -Xswiftc -warnings-as-errors --filter 'Capital|CostBasis|History|Corporate' | on the unchanged source: 6 issues (inventory.lots.isEmpty and lots.count == held.count fail because closed lots stay) | 124 tests in 29 suites pass |
| CostBasisHistoryState | growth for doubled input, fifo, 800 then 1600 trades (cut at the 2030 cutoff by the generator, measured with the same generator) | same test with the trade count raised by a temporary environment variable | before: 4.8 s at 1600 trades, about 3 times per doubling | after: 0.5 s at 800 and 1.5 s at 1600 trades; the cost is linear in the open lots per disposal, not in the trades alone, and the open lots grow with the trades in this generator, so the time still grows about 3 times per doubling. It is near linear in the trades only when the open lots stay bounded |

Disposal timing showed that `CostDisposalState.reduce` held about 95 percent of the evaluation time before the change (11.4 s of 12 s for both policies at 1600 trades). `averageCost` ran for every policy, and every lot was rebuilt with rational arithmetic for each disposal.
| F341 remainder | CardFundingScaleTests.summaryOfACardWithManyLinksKeepsItsExactResults and acceptingAnotherPurchaseKeepsTheExistingLinks (300 purchase links and 100 repayment links) | swift test --jobs 4 -Xswiftc -warnings-as-errors --filter CardFundingScaleTests | pins green on the unchanged code on the first run: reserve 3000, unreserved debt 2000, assigned 6000, 100 actual coverage rows, 200 outstanding amounts of 10 per 300 purchases, 400 links after accepting one purchase. Time before for 400 links: summary 0.57 and 0.66 s, accept 0.57 and 0.67 s | green after the change with the same pins. Time after for 400 links: summary 0.33 s, accept 0.25 s |
| F341 remainder | growth for doubled input (400, 800 and 1600 links, same generator with a temporary multiplier) | same test with a temporary environment multiplier | before: summary 0.57, 1.82 and 5.63 s; accept 0.57, 2.04 and 6.79 s; about 3 times per doubling | after: summary 0.33, 0.65 and 1.29 s; accept 0.25, 0.49 and 0.95 s; about 2 times per doubling |

Phase timing of the 800-link summary before the change: `FundingReassignmentValidation` 0.46 to 0.70 s per call and three calls (index build, validation read, funding evaluation), the per-link loop of `CardFundingValidation.validate` 0.37 s, its coverage loop 0.15 s. `FundingBackingState.resolveAllocations` already grouped uses by allocation and used a set of targets, so it was not the cost; its caller `FundingUseResolution.effective` was.
| G-x-crash-surface-15 remainder (budget categories) | BudgetCategoryScaleTests.categoryRulesSelectTheirSubtreeAmongManyEvents (2000 events over 200 leaves under two roots; root rule 1000, child rule 100, descendants off 0) | swift test --jobs 4 -Xswiftc -warnings-as-errors --filter BudgetCategoryScaleTests | already green at the head, no source change: 0.51 to 0.54 s per evaluation at 3000 events, 1.0 to 1.07 s at 6000, 2.0 to 2.3 s at 12000 (linear) | green with the same pins; the budget builds `categoryRecords` once and walks only the ancestors of one category |
| G-x-crash-surface-15 remainder (context shares) | ReportContextScaleTests.manyContextSharesValidateAndApportionExactly (2000 events, half full references and half shares of 4 out of 10; net spending 14000, unselected 20000) | swift test --jobs 4 -Xswiftc -warnings-as-errors --filter ReportContextScaleTests | already green at the head, no source change: 2.06 s at 5000 events, 3.89 s at 10000, 7.93 s at 20000 (linear) | green with the same pins; `ContextReportAllocation.validate` reads events from `ReportIndex.eventsByID` |
| G-x-crash-surface-15 remainder (categoryMatches) | existing ReportScaleTests.descendantMatchingOverADeepCategoryChainIsLinear (20000 events, chain of 2000 categories) | swift test --jobs 4 -Xswiftc -warnings-as-errors --filter ReportScaleTests | already green at the head | `categoryMatches` tests membership in `ReportIndex.matchingCategories`, a set built once per read |

## Final gate

All commands ran in the residual-performance worktree on the final tree.

| command | result |
| --- | --- |
| swift test --jobs 4 -Xswiftc -warnings-as-errors | pass: 1639 tests in 266 suites, plus 178, 84 and 9 tests in the other targets; no issues |
| ./tools/lint.sh | pass, no output |
| ./tools/openspec.sh validate fix-review-residual-performance --strict --no-interactive | valid |
| ./tools/check-specs.sh | this change passes; the one failing item is the archived fix-review-reporting-ui-app (tasks 30.5 and 30.6 open by design) |

Not run: `./tools/analyze.sh`, `./tools/build.sh` and the Simulator lanes. The change touches only Core sources and Core tests.

## Review corrections

`origin/main` was merged into the branch. The conflicts in `FundingUseResolution.swift` and `CardPaymentEvidence.swift` were resolved by keeping the main-side removal of the `type != .credit` check on the liquid source accounts together with the new `CardRepaymentLookup`. After the merge `swift test --jobs 4 -Xswiftc -warnings-as-errors` passes (1686 tests in 278 suites, plus 178, 91 and 9 tests in the other targets, no issues), `./tools/lint.sh` is clean, and strict validation of this change passes. `./tools/check-specs.sh` passes this change; its one failing item is the archived fix-review-reporting-ui-app, which fails the same way on `origin/main`.
