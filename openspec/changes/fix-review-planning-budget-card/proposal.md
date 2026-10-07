# Proposal

## Why

A code review of the planning budget and card area in VeyrandiCore produced 37 verified findings (`planning-budget-card.json`). The most serious ones show that one trashed card binding makes every card request fail, that archived budget rules silently stop counting, and that budget rule priority, cash-assignment funding, missing-date gaps and tag rules do not follow the stated budget rules. Other findings show cash-assignment ratios that double count a card purchase, card summaries that throw instead of reporting a gap, a payment credit that is not tied to the paid component, cost pricing that accepts contradictory inputs, and missing tests for the stated rollover, FX and boundary rules.

## What Changes

- Budget rules: count archived rules (only trashed rules lose effect), and resolve rule priority by the lowest-number rule group, the same direction as classification rules. Exclusion wins inside one group and raises the review gap. (F322, F321)
- Budget spending inputs: raise the missing selected-date gap only for events that hold consumption; attach tags and contexts through typed tag links and context links (event, component and split targets) in place of the per-split maps; raise a gap for an unclassified refund that meets category-restricted rules. **BREAKING**: `BudgetCalculationSelection.tags` and `.contexts` become `tagLinks` and `contextLinks`. (F320, F351, F329)
- Budget periods: ignore trashed periods in the overlap check; expand periods up to the last calendar day by clamping the final end to 9999-12-31 instead of throwing. (F319, F333)
- Budget results: add a per-period gap list and completeness flag to `BudgetPeriodCalculation`, and end every budget gap text with the period id. Add `capacityExhausted` so a threshold reports an overspent budget when carry removed the capacity. Mark carry from an unfinished period as provisional with a gap on the receiving period. **BREAKING**: `BudgetPeriodCalculation` gains fields and gap texts change. (G-planning-budget-card-4, F331, F332)
- Budget modes and closed bases: reject a period limit or rollover in cash-assignment mode and cash funding in expense-limit mode; require a closed basis for a period that has a closed snapshot (gap if missing) and reject a closed basis for a period without one. Capture selection flags, tag links, context links and closed bases in the calculation context. **BREAKING**: cash-assignment periods no longer accept a rollover. (F327, F330, G-planning-budget-card-3)
- Cash-assignment funding: attribute an allocation to a period by containment, raise a gap for an overlapping or period-less allocation that cannot be attributed, keep card-purchase reassignments to a debt-repayment target in capacity, and block only on funding gaps that concern the target. (F325, F324, F326)
- Card funding: validate only effective bindings and links; do not reject a link dated after the read cutoff; reject a purchase source that is a debt-repayment target; cap a card purchase jointly with direct consumed funding; tie a same-currency payment credit to the requested component and a foreign credit to a single unambiguous paid part. (F318, F353, F340, F339, F336)
- Card summary: convert the reserve with the read's reporting rates and report an unconvertible allocation as a gap; give a zero card debt an exact zero; rename `fundingShortage` to `readFundingShortage` and emit stable gap codes. **BREAKING**: `CardReserveSummary.fundingShortage` is renamed. (F337, F354, G-planning-budget-card-8)
- Card capture: capture allocation target and period, use kind and consumption conversion evidence as named values, in one capturing call. (F342, G-x-invariants-api-13)
- Plan costs: reject a quantity without a unit price and a unit price together with an estimate range; skip trashed components as chain roots in hierarchy validation, and validate the hierarchy in one memoized pass. Document that estimate revisions and quote expiry are records the cost engine does not read yet. (F343, F346, G-planning-budget-card-9, F345)
- Performance with no result change: index budget spending once per evaluation and index card read validation by id. (F352, F341)
- No behavior change, test only: pin repeated card requests (F334) and optional cost totals (F344). Add the missing public-boundary tests for rollover caps, FX gaps, interest, selectors, lifecycle and boundaries. (F803, F347, F359)

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `planning-models`: ADDED requirements for budget rule precedence and lifecycle, budget spending inputs, budget gap attribution, budget mode inputs and closed bases, cash-assignment funding attribution, rollover from unfinished periods, threshold against exhausted capacity, budget period expansion at calendar limits, budget input capture, card reserve read lifecycle, card purchase source, card actual joint cap, card payment credited part, card reserve summary, card funding capture, cost pricing consistency and cost hierarchy lifecycle.

## Impact

Sources in `Sources/VeyrandiCore/Domain/Planning/` (Budget*.swift, CardFunding*.swift, CardPaymentEvidence.swift, CostComponents.swift, PlanCostState.swift) and tests in `Tests/VeyrandiCoreTests/Planning/` and `Tests/VeyrandiCoreTests/FinancialCalculations/`. Docs: `docs/remaining-financial-calculations.md`. No other module uses the budget or card engines, so the public API changes update only the existing tests and fixtures. No new production dependency, target, migration or compatibility path. The app is unpublished, so the breaking API changes update every call site directly.

Not changed here: `FundingAcceptanceValidation.funded` in `FundingAcceptance.swift` keeps its estimate-rate conversion for minimum-reserve checks (Planning funding area); the card summary stops using it. Estimate revision and quote expiry calculation (F345) and operation identity for card requests (F334) are recorded as follow-up decisions, not built.
