# Proposal

## Why

A code review of the planning funding, forecast and goal progress area (`Funding*.swift`, `ForecastRun*.swift`, `GoalProgress.swift` in VeyrandiCore) produced 36 findings. The most serious ones show that a proposal can suggest money that acceptance always rejects, that a funding run can be blocked for ever by an allocation with no money left, that proposals use an undocumented reserve tier, that a future-dated actual can abort a whole forecast, and that conversion rules differ between the funding run, the reserve check and goal progress. The other findings are missing input checks, dead fields and missing tests for the stated rules.

## What Changes

- Forecast: attribute a missing replacement and a covered-outside-horizon gap to the currency of the affected money, so a native currency path cannot report complete while a flow is dropped. Exclude movements on units without financial effect. Do not abort a forecast when a dispute exceeds remaining after future coverage. Record that the forecast starts from net position over all units with financial effect. Skip conversion gaps for currencies that hold no money. (F360, F373, F380, G-8, F366)
- Input checks: require entry precision for user-entered money in funding and forecast records. Require a fixed contribution to use the target currency. Make a protected-reserve target produce protected assignments. Remove the unused allocation period and the unused `FundingAvailability.unassigned(after:)`. (F642, G-5, G-x-16, G-3, F692, F391)
- Acceptance: report incomplete backing as an invalid state, require an active target for new allocations and reassignment destinations, value the reserve check with market rates, keep the stated shortage rule (only non-worsening releases and uses), and reject inconsistent lifecycle records. **BREAKING**: a read with an effective allocation under a trashed target, or an effective use of a trashed allocation, is rejected. (F370, G-1, F382, F371, F362)
- Conversion and backing: select every funding and forecast conversion with the dated direct-or-inverse selection. Skip gaps for zero money and give an ineligible allocation source its own gap. **BREAKING**: `FundingGap` gains `ineligibleSource`. Index records once. (F383, F379, F377, F390)
- Contributions and proposals: ignore a zero minimum reserve as a target, return no fixed or recurring suggestion for a fully funded target, return no suggestion while a source shortage exists, order by priority, explicit order and stable identity only, report the documented shortage for all-or-nothing requests, and omit the target estimate when no rate exists. (G-6, F369, F381, F363, G-2, F364)
- Display and consumption: quantize available and unassigned money downward and document the non-additive displays. Select accepted consumption rates on the actual financial date. (F648, G-4, F361)
- Goal progress: compute in the target currency, skip zero allocations, check the reporting currency, name each gap, and flag a funding shortage. **BREAKING**: `GoalProgressCalculation` amounts use the target currency and the formula identifier is `goal-progress-v2`. (F367, F385, G-11, F368, G-7)
- Tests: add public-boundary tests for goal progress and for funding eligibility. (F832, F817)

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `planning-models`: ADDED requirements for forecast gap attribution, forecast starting basis, forecast movement units, forecast dispute independence, planning money entry precision, funding contribution currency and need, protected reserve assignments, funding acceptance preconditions and shortage, reserve valuation, funding record lifecycle, funding exchange selection, funding backing gaps, proposal order, shortage and acceptance, funding display quantization, accepted consumption rate date and goal progress basis.

## Impact

Sources in `Sources/VeyrandiCore/Domain/Planning/` (`Funding*.swift`, `ForecastRun*.swift`, `GoalProgress.swift`) and matching tests in `Tests/VeyrandiCoreTests/Planning/`. One small mechanical edit outside the owned files: `CardFundingEngine.swift` and `CardFundingBoundaryTests.swift` stop passing the removed allocation period. Docs: `docs/financial-engines.md`, `docs/domain-model.md`, `docs/data-model.md` and `docs/business-models.md`. No new production dependency, target, migration or compatibility path. The app is unpublished, so the breaking API changes update every call site directly.

Not changed here: entry precision for `ObligationTerms`, `DebtDefinition`, split bills and business records (F642 also cites them). Those files belong to other areas, and this change records the rule in the design for them.
