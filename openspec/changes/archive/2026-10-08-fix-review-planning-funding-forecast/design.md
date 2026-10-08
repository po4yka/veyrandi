# Design

## Context

See proposal.md for motivation. The issue file has 36 findings: 32 confirmed and 4 uncertain (G-8, F382, F368, G-7). In this change, G-n is short for the issue id G-planning-funding-forecast-n. Each confirmed behavior fix starts from a failing public-boundary test. An uncertain finding starts from a test that pins the current behavior; code changes only if the test shows the behavior breaks a stated rule. Pure Core code only: no store, network, UI or concurrency change. All types stay immutable and `Sendable`. Pre-release policy applies: no migration, legacy decoder or compatibility shim; every call site changes in the same commit.

Public test boundaries: `ForecastRun.evaluate` and `ForecastRead` (`ForecastRunBoundaryTests`, `ForecastRunTests`); `FundingDefinition`, `FundingAssignment`, `FundingUse` and `FundingEngine.contributions` (`FundingTests`, `FundingContributionTests`); `FundingEngine.evaluate`, `propose` and `accept` (`FundingEngineBoundaryTests`, `FundingEngineTests`, new `FundingAcceptanceBoundaryTests` and `FundingProposalBoundaryTests`); consumption through `FundingEngine.evaluate` (`FundingConsumptionTests`, `FundingAcceptedUseTests`); `GoalProgress.evaluate` (`RemainingGoalTests`, new `GoalProgressBoundaryTests`). No private function is tested directly.

## Goals / Non-Goals

- Goal: every conversion, quantization and lifecycle rule in the funding and forecast engines follows the documented rule, and a failure names its cause.
- Non-goal: change ledger, obligation, budget or card funding rules. `CardFundingEngine.swift` is untouched because the allocation `period` field is kept (F692).
- Non-goal: entry precision for `ObligationTerms.due`, `DebtDefinition.principal`, split bills and business records (F642 cites them). The same `requireEntryPrecision` call belongs in those constructors, and their areas own the files.
- When the docs do not settle a rule, the conservative option wins: fail closed or report a gap; never invent money.

## Decisions

### Forecast coverage attribution (F360)

`ForecastRunCoverage.native` matched a replacement gap only through the replacement obligation, which is the missing record. Decision: match `.replacement(X)` through the assumptions with `replacedBy == X`: the path currency is the assumption money currency, and an assumption without money marks every path. Match `.coveredOutsideHorizon(obligation, actual)` through the obligation due currency or the covered actual money currency (from `PaidCoverage.amounts`). Alternative: record the currency inside the gap. Rejected because `ForecastGap` is public and the lookup already exists.

### Forecast starting basis and movement units (G-8, F373)

G-8 (uncertain): the forecast has no accounts, so it cannot apply funding liquidity. The docs say "the current balance is the starting basis". Decision: pin and document the net-position basis (credit and investment included) with a test; no code change. A liquid-only forecast needs accounts in `ForecastRecords` and is a product decision. F373: `captureActuals` builds the unit set from units with financial effect, so a movement on another unit throws `missingReference`. The ledger already rejects this state, so only directly built reads change.

### Forecast dispute (F380)

A dispute does not change any flow, and the calendar validates it against current coverage. Decision: drop the amount comparison from `captureObligations`; keep the currency and nonnegative checks. Alternative: recompute remaining from coverage dated on or before the cutoff. Rejected because it duplicates the calendar rule for no flow effect.

### Entry precision (F642)

Decision: call `requireEntryPrecision` in `FundingDefinition` (target, minimum reserve, fixed amount), `FundingAssignment.money`, `FundingUse.money`, `ForecastAssumption.money` and the forecast balance floor. The assignment `targetEstimate` is a calculated value already checked by `PlanningValidation.conversion`, so it is not checked again. Suggested proposal money is floored to the minor unit, so proposals stay valid.

### Fixed contribution currency (G-5, G-x-16)

Decision: `FundingDefinition.init` requires a fixed amount to use the target currency, or the minimum reserve currency when there is no target amount. A top-up or amount-by-date policy without a target stays valid: the engine models it as the explicit unavailable state "missing target amount". The optional budget limit and statement checks in G-x-16 are not done: the budget currency is unknown to the period, and `minimumPayment` has no consumer.

### Allocation period and availability (F692, F391)

F692: `FundingAllocation.period` is read by `BudgetCashFunding.swift` to scope budget cash funding, so the field is not dead. The funding run reserves backing for every effective allocation across current and future periods (f-100). Decision: keep the field, pin the funding run behavior with a test and state it in `docs/financial-engines.md`. F391: remove `FundingAvailability.unassigned(after:)`, because `FundingEngine` already defines unassigned on outstanding assignments and shortage. Keep `available` and `deficit`. The two tests that used the method move to `FundingEngine.evaluate` with the same numbers.

### Protected reserve (G-3)

Decision: derive protection from the target. `propose` marks the assignment protected when the target purpose is protected reserve or the request asks for it. `accept` rejects a new allocation to a protected-reserve target whose assignment is not protected (`invalidState`). Reassignment already inherits the flag. Alternative: remove the enum case. Rejected because the docs say protected reserves stay explicit.

### Acceptance (F370, G-1, F382, F371)

F370: when the candidate is incomplete and the mutation is not a release without new gaps, throw `invalidState("incomplete funding backing")`. Keep `outOfRange("funding shortage")` only for a real shortage. G-1: before evaluation, require each new allocation target, and each destination allocation of a new reassignment, to exist and be active. Records already stored stay readable. F382 (uncertain): a reassignment adds a destination allocation, and the docs allow only releases to reduce an existing shortage. Decision: keep the rejection (fail closed), pin it with a test, and state it in `docs/financial-engines.md`. F371: `funded` builds its context from the read rates only; the retained assignment rate stays evidence for target coverage.

### Funding record lifecycle (F362)

The trash cascade is the adapter's job through reviewed redistribution. Decision: `FundingRecords.validate` rejects an effective allocation whose target is trashed and an effective use whose allocation is trashed (`invalidState`). Archived records keep financial effect. Skipping the record instead was rejected because it hides an inconsistent store. G-1 stays an acceptance check for new allocations because it needs an active target, which is stricter than financial effect.

### Exchange selection (F383, F364)

`FundingArithmetic.converted` took only an exact-direction rate with first-match choice, while the reserve check and goal progress use `ExchangeSelection`. Decision: `converted` takes the cutoff and uses `ExchangeSelection.select` (direct or inverse, latest date, conflict detection) with the default policy. The funding run, the proposal factor, the forecast reporting path and the forecast coverage test all call it. Rate uniqueness per ordered pair stays. A conflict now fails at evaluation, not later at acceptance. F364: the target estimate still needs a direct rate because `PlanningValidation.conversion` checks the source-to-target pair; when none exists the assignment omits the estimate instead of throwing.

### Backing gaps (F366, F379, F377, F390)

F366 and F379: a zero amount contributes nothing, so a zero balance or zero outstanding allocation skips the rate lookup and source lookup; the forecast path builder also skips the conversion gap for a currency whose start and changes are all zero. F377: add `FundingGap.ineligibleSource(unit)` and use it when the source unit is in the excluded list; keep `.balance` for an eligible unit without an anchored balance. A missing source unit record still throws `missingReference`. F390: `resolveBalances` and `resolveAllocations` index accounts, units and uses by id once. This is a pure refactor guarded by a characterization test with many records; there is no red state and no timing assertion.

### Contributions and proposals (G-6, F369, F381, F363, G-2)

G-6: use the minimum reserve as the desired amount only when it is positive. F369: fixed and recurring return no suggestion when the known need is zero; they keep the stated amount otherwise because the docs say a fixed contribution retains its stated amount. F381: with a nonzero exact shortage, the proposal state starts with zero pool capacity. F363: the comparator drops the reserve tier. G-2: shortage is the request minus the floored coverable amount; the suggestion is that amount when it fits or partial funding is allowed, and 0 otherwise. The `docs/domain-model.md` example (80 requested, 70 available, shortage 10) is the contract.

### Display quantization (F648, G-4)

Decision: `available` and `unassigned` round down; `assigned` stays half-even; `shortage` stays ceiling; `deficit` stays half-even. The three displays can differ from exact arithmetic by less than one minor unit, and the docs say so; adding a rounded-derived display was rejected because it would let `unassigned` understate what a proposal can assign. Exact values stay in `netCash` and `exactShortage`.

### Consumption rate date (F361)

`consumptionValue` selects with `asOf` equal to the component financial date from the existing components tuple. The rule in the docs and the Historical card conversion evidence requirement both name the actual date.

### Goal progress (F832, F368, F367, F385, G-7, G-11)

F367 and G-11: compute in the target currency when the target has an amount, otherwise in the reporting currency. This removes the unneeded reporting rate for a same-currency goal, and the target never needs conversion, so the "target FX" gap cannot occur. Allocation gaps become "goal assignment FX SRC/DST" with the missing pair. An absent target amount becomes "goal target missing". F385: skip allocations with zero outstanding; require `context.reportingCurrency == funding.read.reportingCurrency`, else `invalidValue("goal funding basis")`. Rates stay the caller's explicit context rates. G-7 (uncertain): the docs say FX changes alter estimated coverage, so live context rates are the coverage basis and the retained estimate is dated evidence. Decision: pin with a test, document it, no code change; the unused estimate stays because the domain model retains it. F368 (uncertain): funded means assigned, but a positive `funding.exactShortage` means some assigned money is not backed. Decision: add the gap "funding shortage", which makes the result partial (conservative). The formula identifier becomes `goal-progress-v2` because amount currency changes.

### Tests only (F832, F817)

F832 tests cover ratio, inactive goal, target-less goal, incomplete funding and multi-currency allocation; FX cases are written with the F367 and F385 groups so they assert the final contract. F817 asserts the exact excluded unit identities and adds an archived-account case: an archived account or unit is not eligible backing (`eligible` already requires active state), so the unit is excluded.
