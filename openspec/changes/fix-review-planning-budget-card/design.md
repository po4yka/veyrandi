# Design

## Context

See proposal.md for motivation. The issue file `planning-budget-card.json` holds 37 issues: 33 confirmed and 4 uncertain (F332, F342, F334, F344), each decided below. Pure Core code only: no store, network, UI or concurrency change. All types stay immutable and `Sendable`. The pre-release policy applies: no migration, legacy decoder or compatibility shim, and every call site changes in the same commit. No code outside the budget and card engines reads the changed types, so only tests and fixtures need call-site edits.

Public test boundaries: `BudgetEngine.evaluate`, `BudgetPeriodEngine.periods` and `BudgetPeriodCalculation.reaches` for budgets (`Tests/VeyrandiCoreTests/Planning/Budget/`); `CardFundingEngine.accept` and `.summary` for cards (`Tests/VeyrandiCoreTests/FinancialCalculations/`); `CostPricing.init`, `CostComponent.validateHierarchy` and `PlanCostEngine.evaluate` for costs (`Tests/VeyrandiCoreTests/Planning/`). Capture tests compare `FinancialCalculationResult.context.inputs`. No test needs `@testable`.

Gap tests match by prefix (`hasPrefix("budget funding period")`) because the gap-attribution decision appends the period id to every budget gap text.

## Goals / Non-Goals

- Goal: every budget and card rule in the review has an observed test, and a fail-closed behavior where the docs do not settle the rule.
- Goal: no silent zero, no throw where the spec says gap, and no money invented by a heuristic.
- Non-goal: estimate revision calculation, card request operation identity, or changes to the shared funding engine (`FundingAcceptance.swift`, `FundingBackingState.swift`).

## Decisions

### Cash-assignment funding (F325, F324, F326, F327)

Allocation attribution (F325): the docs do not define `FundingAllocation.period`, and the current exact-equality match silently adds a known zero. Decision: an allocation counts when its period lies inside the budget period (equality is a special case), or when it has no period and the budget period contains the cutoff. A disjoint allocation is ignored, because it belongs to another period. An overlapping but not contained allocation, and a period-less allocation for a past or future period, cannot be attributed: they raise "budget funding period" and capacity is unknown. This is the conservative choice (fail closed; never a known zero). Alternative: split an overlapping allocation pro rata by days. Rejected: it invents a distribution the user never stated.

Capacity net of card purchases (F324): spending counts a card purchase in full, so capacity must not also lose it. `CardFundingMutation.make` records a purchase as a `.reassigned` use to the repayment reserve. Decision: when computing the assigned amount, add back reassigned uses whose destination target has purpose `debtRepayment`; keep subtracting released uses and reassignments to other targets. `outstanding` (remaining) is unchanged, so `capacity - spending = remaining` holds for the card flow. Limit of this heuristic: a manual move into a repayment reserve with no purchase is also added back. The budget has no link to the card request, so it cannot tell the cases apart; the docs state this rule. Alternative: let the budget read the card links. Rejected: the budget would then depend on `CardFundingRead` and its validation.

Relevant gaps only (F326): `assigned` and `outstanding` depend on allocations, uses and the budget rate table, not on balances of other units. Decision: replace `isComplete` with a filter. A `.balance` gap blocks only when the unit is the source of a target allocation. A `.conversion` gap blocks only when its source currency is the currency of a target allocation. This may still over-block when a balance conversion shares a currency with an allocation; that is the conservative direction. A missing `outstanding` entry gets "budget funding outstanding" instead of the FX text.

Mode inputs (F327): the cash path sets effective capacity to the assignment, so a computed carry is never used. Decision: validate the mode instead of ignoring input. Cash mode rejects a period limit and a rollover other than none; expense mode rejects cash funding. The carry in cash mode is zero because rollover is none. Alternative: apply carry in cash mode. Rejected: outstanding backing is already moved by the user into the next allocation, so carry would count it twice. The existing cash test used signed rollover and changes to none.

### Gap attribution, completeness and threshold (G-planning-budget-card-4, F331)

Gaps were global strings and `spendingKnown` was local. Decision: `BudgetCalculationState.include` collects the gaps of one period in a local list, removes duplicates in order, appends " period <id>" once, stores the list in a new `BudgetPeriodCalculation.gaps`, and appends it to the result list. `isComplete` is `gaps.isEmpty`. Spending stays a non-optional partial sum because a consumer needs the known part; completeness tells whether it is exact. The existing "budget capacity <id>" text keeps its id and gains no second suffix.

Threshold (F331): the spec requires a positive stated capacity. Decision: stated capacity is the converted limit (expense mode) or the assigned amount (cash mode). A new `capacityExhausted` is true when stated capacity is positive, effective capacity is not positive, spending is known and positive. `reaches` returns `true` when the ratio is nil and `capacityExhausted`; otherwise it keeps its behavior. The ratio stays nil because a division by a non-positive denominator has no meaning. Zero stated capacity (F653) stays unavailable.

### Rollover from unfinished periods (F332, uncertain)

The spec says to recalculate later periods, and does not say whether carry from an unfinished period is final. A fail-closed rule would make the next capacity unknown while the current period runs, which hides a useful projection. Decision: keep the value and mark it. A period is unfinished when its end is after the cutoff. Carry from an unfinished period sets `carryProvisional`; the receiving period lists "budget carry provisional" and passes the state on while carry flows. The source period is not marked, so the current period stays complete. Rollover mode none never sets the state. The test comes first; it fails on the current code, because no gap exists, so the fix proceeds.

### Budget periods (F333, F319)

Period expansion (F333): the end is always computed from the next boundary. Decision: when the next boundary is beyond the supported calendar, the final period ends on 9999-12-31 and the loop stops. A private helper returns nil for the next boundary only for the date-range failure, not for cycle-size overflow, so `.years(Int.max)` still throws. Alternative: end at the previous boundary. Rejected: the period would lose days that exist.

Trashed periods (F319): the overlap check runs over periods with `hasFinancialEffect`, as the debt, deposit and recurrence validators do. Identity, space, budget and currency checks keep running over all periods. A trashed period has no result row, as before.

### Spending selection (F320, F351, F329, F322, F321)

Missing date (F320): the gap is raised only if the event has a consumption component (`consumption(_:event:)` is true for at least one component). The cutoff check stays first. This matches the report engine, which defers its date gap until the event has selectable rows.

Tags and contexts (F351): the budget keyed tags and contexts by split id, so unsplit components never matched. Decision: `BudgetCalculationSelection` holds `tagLinks: [TagLink]` and `contextLinks: [ContextLink]`, the same types the report engine reads. A slice gets the tags whose link targets its event, its component, or its split, and the contexts of effective event links. Validation requires each link target to exist in the ledger (event, component or split) and each tag or context reference to be in the Space. Context links to plans, obligations and places do not concern the ledger and are ignored. An apportioned context link needs a share rule the budget has not defined. Decision: a slice that matches a rule only through an apportioned link raises "budget context share" and is not counted, so no amount is invented. Alternative: scale by the share as the report engine does. Rejected for now: it is a separate product rule and the finding does not ask for it.

Unclassified refund (F329): a split-less component has no category. For an expense, no match is the natural rule. For a refund, silence means the original expense counts while its refund does not. Decision: when a split-less refund is not selected and some active inclusion rule is restricted by category, raise "budget unclassified refund". The amount is not counted. Inheriting the original classification is not possible because the refund has no link to its expense in this input.

Archived rules (F322): rules are filtered by `hasFinancialEffect`, as budget, periods, events and splits are. Severity in the review was high; the behavior change is one predicate.

Priority (F321): classification rules use "lower priority wins". Decision: budget rules use the same direction, so users learn one rule. The current code uses the highest number for the review gap only. New resolution: take the matching rules with the lowest priority number; if they all include, include; if any excludes, exclude, and if both kinds exist raise the review gap. If nothing matches, apply the default (include when no active inclusion rule exists). The existing test uses equal priorities and stays valid.

### Closed bases (F330)

`closedSnapshot` was never read. Decision: the snapshot reference marks a period as closed; the retained basis supplies its value. Missing basis for a snapshot period is a gap, because the caller can retry with the retained read. A basis for a period without a snapshot is an invalid input, because it would show divergence for a period that was never closed. The existing divergence test adds a snapshot reference.

### Calculation capture (G-planning-budget-card-3)

Decision: capture the non-record inputs as named values on records the result already captures. The budget record gets `dateBasis`, `includeCategoryDescendants` and `tagLinks` (sorted, canonical text of target and tag). Context links are captured as records, because they have metadata revisions. Each period record gets `closedBasis` (exact) and `cashFundingTarget` (label) when present. `PlanningValidation.unique` on field names and the `capturing` merge keep conflicts visible. Alternative: retain the selection in the result. Rejected: the result type is shared by calculation snapshots, which store input revisions.

### Card read validation (F318, F353, F341, F339)

Lifecycle (F318): bindings and links are filtered by `hasFinancialEffect` before uniqueness checks and the binding loop. Identity uniqueness of binding ids and link ids stays over all records, and space scope is checked on all. This lets a card be rebound after a binding is trashed.

Cutoff (F353): `actual` gets a flag. `validate` passes "no cutoff check" for existing links, as `FundingUseResolution` tolerates future consumption; `accept` keeps the check for the new request.

Index (F341): `validate` builds dictionaries for events by component id, uses by id, and links by actual once and passes them down. Validation order and errors do not change.

Joint cap (F339): repayments already share one cap, because `FundingUseResolution.effective` caps all consumed uses of a component, linked or not. The gap is the purchase side, where a reserve reassignment and a direct consumed use back the same expense. Decision: for a purchase request, add the consumed native amount from `FundingUseResolution.effective(in:).coverage` for that component to the reserve total before the cap check. The result is computed once per validation and reused for every link. Alternative: reject any request for an actual that has a consumed use. Rejected: it blocks a legitimate split between envelope consumption and reserve.

### Card purchase source and payment evidence (F340, F336)

Source (F340): `make` and `existingUse` reject a source allocation whose target has purpose `debtRepayment`. This covers other cards' reserves and any repayment fund, not only bound targets, because none of them holds category money. A refund or credit still requires the binding target as source.

Credited part (F336): a same-currency payment is one component with a liquid side and a card side (`FundingUseResolution.isCardRepayment` reads the same shape). Decision: the incoming card movements come from `actual.component` only. A foreign payment has separate paid and received parts, tied by amounts and the accepted conversion, which is ambiguous when two payments have the same amounts. Decision: require exactly one outgoing principal component in the event for the foreign branch; otherwise reject. Alternative: an explicit link between the parts. Rejected: no record carries it, and a new link type exceeds this change.

### Card summary (F337, F354, G-planning-budget-card-8, F334)

Reserve (F337): `FundingAcceptanceValidation.funded` converts with the allocation estimate rate when present and throws `currencyMismatch`, which suits the minimum-reserve check in the target currency, not the reporting reserve. Decision: the summary sums `run.outstanding` of the target allocations through `context.converted` (read rates). Each unconvertible allocation adds a "card-reserve-rate" gap, and then `unreservedDebt` is nil, since a partial reserve would overstate unreserved debt. `funded` is not changed here; it belongs to the funding acceptance code.

Zero debt (F354): a zero debt becomes an exact zero in the reporting currency without conversion.

Shortage and gap vocabulary (G-planning-budget-card-8): the shortage is a figure of the whole funding read. Decision: rename the field to `readFundingShortage` and document it. A per-card shortage needs a per-target backing model that the funding engine does not have. Gaps map to "funding-balance <unit id>" and "funding-conversion <SRC>/<DST>", sorted, because a `Set` order is not stable.

Idempotency (F334, design gap): a stale-read retry is rejected by the basis check, and a repeat on a fresh read is a second partial reserve by design; the cumulative cap limits it. An operation identity would add a field and replay rules that no spec requires. Decision: no code change. A test pins both behaviors, and `docs/remaining-financial-calculations.md` states that partial reserves are separate requests.

### Card capture (F342, G-x-invariants-api-13)

Revisions cover most edits, but a use kind, an allocation target or period, and a consumption rate have no field in the captured record, so `capturing` cannot see a conflict between two reads with equal revisions. Decision: add named values: allocation `target` and `period`, use `allocation` and `kind` (explicit text, not `String(describing:)`), and `consumptionRate` as a rate value. Events are collected into one array and passed to a single `capturing` call, which removes the per-event rebuild and sort.

### Plan costs (F343, F344, F346, G-planning-budget-card-9, F345)

Pricing (F343): validation moves to `CostPricing.init`. A quantity without a unit price is rejected, because the engine ignores it. A unit price with a non-empty estimate range is rejected, because the engine ignores the range. A unit price without a quantity keeps meaning quantity one; the docs state `quantity * unit price` and a single item is natural. The `RemainingPlanFixture` passes a quantity with a nil price and changes to pass it only with a price.

Required flag (F344, uncertain): the docs do not say optional costs leave the totals. Decision: no code change. A missing optional price keeps the totals unknown and keeps the gap, which is the fail-closed reading. A test pins it; the docs state that `required` affects completion only.

Hierarchy lifecycle (F346): chains start only from components with financial effect. A trashed parent of an effective child stays supplied and is handled by the engine gap.

Hierarchy cost (G-planning-budget-card-9): one iterative pass with a verified set. A component is checked against its parent once (space and variant per edge, which is transitive), a cycle is found through the current path, and a verified ancestor stops the walk. No depth limit is added.

Estimate revisions (F345): the docs say an expired quote marks the result stale, but `PlanCostEngine` never reads `EstimateRevision`. Reading it needs a rule for the effective revision and an as-of instant, while the context holds only a financial date. Decision: do not build it now. The docs state that revisions and expiry are records the cost engine does not read yet. This is a recorded gap, not a closed feature.

### Budget performance (F352)

Decision: build a spending index once per evaluation: the unit-to-account map, the category parent map, and the effective events sorted by selected day. Each period finds its events by binary search. Events with a consumption component and no selected date go to one list that adds the gap to every period. Results and gap order do not change, so no new red test exists; the group tests above are the characterization.

## Risks / Trade-offs

- Renamed and replaced public fields (`tags`/`contexts`, `fundingShortage`) break callers; only tests use them today.
- The reserve add-back for repayment-reserve reassignments is a documented heuristic.
- Over-blocking by shared currency in cash funding gaps is accepted as conservative.
- Performance changes have no red tests; correctness is protected by the behavior tests of the same groups, and large-input tests only prove completion.
