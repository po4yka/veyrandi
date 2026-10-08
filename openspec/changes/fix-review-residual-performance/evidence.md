# Evidence

TDD applies to every item. The three items are performance work, so the first test of each item pins the current results on a realistic input and stays green through the optimization. A wall-clock bound is not asserted, and each scale test carries only the generous `.timeLimit(.minutes(1))` trait. Times come from a debug build with the tests of one run in parallel.

| item | test | command | red | green |
| --- | --- | --- | --- | --- |
| CostBasisHistoryState | CostBasisHistoryScaleTests.historyOfManyTradesKeepsItsExactResults, 2 cases (fifo and average, 800 alternating trades) | swift test --jobs 4 -Xswiftc -warnings-as-errors --filter CostBasisHistoryScaleTests | pins recorded from the unchanged code and green there: fifo retained 45050, disposed 75150, gain 64250, 100 open lots; average retained 42020, disposed 78180, gain 61220. Time before: fifo 4.3, 5.3 and 5.8 s, average 6.1 and 6.5 s per evaluation | green after the change with the same pins. Time after: fifo 0.55 and 0.60 s, average 1.61 and 1.67 s |
| CostBasisHistoryState | the new check that the history inventory has only open lots, plus the changed assertions in CostBasisHistoryValidationTests.recordOrderDoesNotChangeTheResult and sellDrawsFromTheSameDayBuyWhateverTheIDs | swift test --jobs 4 -Xswiftc -warnings-as-errors --filter 'Capital|CostBasis|History|Corporate' | on the unchanged source: 6 issues (inventory.lots.isEmpty and lots.count == held.count fail because closed lots stay) | 124 tests in 29 suites pass |
| CostBasisHistoryState | growth for doubled input, fifo, 800 then 1600 trades (cut at the 2030 cutoff by the generator, measured with the same generator) | same test with the trade count raised by a temporary environment variable | before: 4.8 s at 1600 trades, about 3 times per doubling | after: 0.5 s at 800 and 1.5 s at 1600 trades; the remaining growth is the open lots per disposal |

Disposal timing showed that `CostDisposalState.reduce` held about 95 percent of the evaluation time before the change (11.4 s of 12 s for both policies at 1600 trades). `averageCost` ran for every policy, and every lot was rebuilt with rational arithmetic for each disposal.
