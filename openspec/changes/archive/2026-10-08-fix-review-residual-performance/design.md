# Design

## Context

See proposal.md for the motivation. All timings in this change come from a debug build (`swift test`), run on one machine with other tests in parallel, so they show the order of growth and not an absolute budget. The tests use the `.timeLimit(.minutes(1))` trait, but it only catches a hang: the code before the change took 4 to 7 seconds per evaluation and also passes it. The scale tests therefore pin exact results, and the growth for doubled input is recorded in evidence.md and not asserted. The history test also checks that the inventory holds only the open lots, which is the data shape that its cost depends on. The funding, budget and context tests have no structural guard.

Before each optimization an equivalence test pinned the current results on a realistic input, and it stayed green through the change. Growth was measured by doubling the input.

## Decisions

### CostBasisHistoryState (F282 remainder)

Profiling a 1600-trade history showed that almost all time was in `CostDisposalState.reduce`, called once per disposal:

- `averageCost` summed the cost of every lot with exact rationals on each disposal, although only the weighted average policy reads it.
- Every lot, touched or not, was rebuilt with rational scaling and subtraction, and a linear `allocations.first(where:)` ran per lot.
- The inventory kept every lot ever bought, so each disposal worked on closed lots too.
- The inventory carried an input list that grew by one revision per trade and was copied and scanned on every disposal.

Decisions:

- `reduce` computes the average only for the average policy, builds a dictionary of the sold quantity per lot and a set of held lots once, and returns an untouched lot unchanged. For the average policy an untouched lot is revalued at the average and skips the removal arithmetic, because removing zero is the identity.
- `CostBasisHistoryState` settles the inventory after each acquisition, disposal and reviewed corporate action. Settling keeps only lots with a positive quantity and drops the input list. A closed lot cannot take part in a later disposal: a first-in first-out or average allocation skips a lot with zero quantity, and a selected-lot disposal of a closed lot now fails as a missing reference instead of an out-of-range cap, which is still a failure. A reviewed corporate action already replaces the whole inventory with its own lot list, so a closed lot never survived it.
- The input list is dropped from the running inventory because `CostBasisEngine.evaluate` captures the inputs of the position, lots, trades, disposals, events, account units and actions in the calculation context. The list per disposal result was a second copy that cost O(trades) per disposal and O(trades squared) memory. The public `CostBasisEngine.dispose` keeps its contract and still appends the trade to the inputs of the inventory that it receives.
- Alternatives rejected: an incremental inventory with in-place mutation needs a new `CostBasisDisposal` contract, because that value stores the previous and the new inventory of every trade. That is a larger redesign than the finding asks for. Keeping closed lots and skipping them in each loop leaves the per-disposal copy and the uniqueness check linear in all lots ever bought.
- The remaining cost is linear in the open lots per disposal, not in the trades alone, with a small constant for the first-in first-out policy. The cost is near linear in the trades only when the open lots stay bounded. In the generator of the scale test the open lots grow with the trades, so the first-in first-out time still grows about 3 times per doubling (see evidence.md). The weighted average policy revalues every open lot by definition, so it stays proportional to the open lots per disposal.

Break: `CostBasisHistory.inventory` no longer lists closed lots, and the `inputs` of its inventory and of the disposal results of a history are empty. No consumer in `Sources` reads either. Two existing assertions that expected zero-quantity lots change to the new rule.

### Card funding (F341 remainder)

Phase timing of the card summary of 800 links showed `FundingReassignmentValidation` at about 0.5 to 0.7 seconds per call, called from `FundingUseResolution.effective` once per index build and once per funding evaluation, followed by the per-link loop of `CardFundingValidation.validate` and its coverage loop.

Decisions:

- `FundingReassignmentValidation.validate` builds an allocation dictionary and a use ID set once, instead of two `first(where:)` scans per reassigned use and one `contains` scan per reassignment.
- `FundingUseResolution` builds one `CardRepaymentLookup` (units and accounts by ID) per call, and `isCardRepayment` reads the account of a movement from it.
- `CardFundingIndex` gains dictionaries of effective bindings and effective allocations, the sets of debt repayment targets (any state for the allocation rules, effective for a binding), and the same lookup. `CardFundingValidation.binding`, `existingUse`, `isRepaymentReserve`, `CardPaymentEvidence.validate` and `CardFundingMutation.make` take the index instead of the read.
- A duplicate ID keeps the first record, as `first(where:)` did, and the record sets validate unique IDs before these lookups run, so results do not change.
- `FundingBackingState.resolveAllocations` already groups uses by allocation and uses a set of targets, so it needs no change.
- Alternative rejected: caching the effective use resolution between the index build and the funding evaluation. It saves a constant factor and adds shared state between two public entry points.

### G-x-crash-surface-15 remainder

At the current head `ReportIndex.matchingCategories` is a set built from the catalog once per read, `ContextReportAllocation.validate` reads events from `ReportIndex.eventsByID`, and `BudgetSpendingIndex` builds `categoryRecords` once per evaluation and walks only the ancestors of one category. All three are linear in the record count already, so the finding is fixed. This change adds a budget test and a context report test with realistic data and confirms linear growth by doubling the input (see evidence.md). It changes no source for this item. A memoized ancestor walk would only help category trees of unrealistic depth and is not added.

## Risks / Trade-offs

- A selected-lot disposal row that names a closed lot now reports a missing reference instead of an out-of-range cap. Both are failures, and no test pins the old error kind.
- The scale tests measure a debug build. A release build is faster by a constant factor and has the same growth.

## Migration Plan

None. The app is unpublished. Rollback is reverting the commits.
