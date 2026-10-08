# Design

## Context

See proposal.md for motivation. Forty-one findings in `capital-assets.json` are confirmed and one (G-capital-assets-13) is uncertain. Pure Core code only: no store, network, UI or concurrency change. Types stay immutable and `Sendable`. The pre-release policy applies: no migration, legacy decoder or compatibility shim; every call site changes in the same commit. Only `Sources/VeyrandiCore/Domain/Capital/` and its tests are owned here, plus the one-line `ValuationInput` removal in `RecordFamilyCoverage.swift`.

Public test boundaries: `AssetPositionRun.evaluate` (holding groups, file `Tests/VeyrandiCoreTests/Capital/AssetHoldingTests.swift`), `CostBasisEngine.evaluate(records)` (history groups, `CostBasisHistoryTests.swift` and a new `CostBasisHistoryValidationTests.swift`), `CostBasisEngine.dispose` and `evaluate(request)` with `corporateAction` (disposal and lot adjustment groups, `CostBasisCalculationTests.swift` and `CorporateLotAdjustmentTests.swift`), `CapitalDayCount.yearFraction`, `ValuationEngine.evaluate`, `PortfolioAllocationEngine.evaluate`, `NetWorthEngine.evaluate`. Captured evidence is tested through `result.context.inputs`. The helpers in `CapitalCalculationFixture` get small additions for assets, events and account units.

Shape changes first. These fix tasks change public signatures; do them first, update all call sites and existing tests in the same commit, and keep the suite green before the behavior tasks: 4.2 (remove `corporateAdjustment`), 12.2 (rename to `currentBasis`), 2.2 and 8.2 (position-bound adjustment, per-unit distribution, dated distributions), 9.2 (`basisTreatments` rename), 15.2 (`Asset` in the holding input) and 42.2 (delete `ValuationInput`). Each of these has a behavior test that is written red against the final API.

## Goals / Non-Goals

- Goal: one defined rule for every ambiguous same-day, multi-position and missing-input case, with fail-closed or gap behavior and no invented money.
- Goal: test every branch of the stated capital contract through its public boundary.
- Non-goal: lot-level data inside the holding. A holding with a FIFO or selected-lot policy and no supplied cost stays unknown with a gap.
- Non-goal: a time of day for financial dates.
- Non-goal: change Debt, Deposit or Installment files, or any engine outside `Capital/`.

## Decisions

### Same-day order (F247, F246)

Alternatives: evaluate the net quantity of the day (hides an intermediate oversale that is a real error), or order by record creation time (not part of the domain input). Decision: fixed groups, ID last. Holding: actions, then increases, then decreases. History: existing order (actions, opening lots, then trades) with buys before sells. The rule that actions see the start-of-day quantity is the only reading that does not depend on the time of a trade. Two non-commuting actions (split, conversion, quantity adjustment) for one position on one date fail with `invalidValue("same-day corporate actions")`; the date needs a human decision, so no guess. A distribution commutes with them because it uses the start-of-day quantity. Validation and the holding check every action of a date against the asset held at the start of that date, so a distribution of the old asset next to a conversion does not depend on record IDs (G-capital-assets-8). Test boundary: both ID orders in one parameterized test per engine, using fixed UUIDs that sort in each order.

### Position-bound actions and per-unit distributions (F252, G-capital-assets-5, F275)

`CorporateActionKind.quantityAdjustment(position:increase:quantity:)` carries the `ScopedReference<AssetPosition>`; the type makes a position-less adjustment impossible. Holdings and history skip an adjustment for another position. `distribution(perUnit:)` keeps `Money`. `AssetHolding.distributions` becomes `[HoldingDistribution]` with `date` and an exact `ExactQuantity` money value equal to start-of-day quantity times ownership times the per-unit amount; no entry for zero quantity. The value stays exact because rounding is a presentation step. `AssetMovementKind.corporateAdjustment` is deleted: it could only increase, and `CorporateAction.quantityAdjustment` covers both directions with a position and a basis rule. No other area uses it (`rg` found only Capital and tests).

### Holding basis (F250, F249, F248)

Up-front validation (shared with G-capital-assets-10): every supplied cost is a non-negative money amount; all supplied costs and the position cost share one currency; a mix fails with `currencyMismatch` and a scalar unit with `invalidValue("movement basis")`. When quantity reaches zero, basis becomes known zero in the unit of the previous basis (or stays unknown, with no gap, when it was unknown and nothing remains to be unknown); a supplied cost that differs from the known basis fails with `invalidValue("movement basis")`, which is the conservative reading of "dispose everything". Alternative: accept the supplied cost and leave an orphan basis; rejected because it keeps money on zero units. When no cost is supplied on a decrease: average policy reduces basis by new/old quantity (exact rational), any other policy keeps the existing "unknown with gap" result, because the holding has no lot data and throwing would reject records that the spec says may have unknown cost. An increase into a non-empty position without cost stays unknown with a gap.

### Quantity adjustment treatment (F251, F280)

The existing `conversionBasis` map is renamed `basisTreatments` and also serves quantity adjustment decreases, so one `CorporateBasisTreatment` switch handles conversions and decreases, as the lot engine already requires. A missing treatment is unknown with "unknown adjustment basis". An increase uses `adjustmentCosts`: previous basis plus cost, or the cost alone when the old quantity is zero (same rule as the movement path). F280 is a documentation fix: ratios stay `ExactDecimal`. Because `ExactDecimal` multiplication already fails closed on precision loss, the only rule to state is that a reverse split with a non-terminating ratio uses a quantity adjustment decrease with a basis treatment. Alternative: integer numerator and denominator ratios; rejected as a new type for a case the existing adjustment already expresses.

### Side-input validation and evidence (G-capital-assets-10, F253, F268)

One internal validation runs in `AssetPositionRun.evaluate` after the scope checks. Key rules are in the spec. Evidence: one internal function builds the input revisions for a holding input, with the supplied cost as an `.exact` value and the treatment as a `.label` value on the movement or action record. `ValuationEngine` uses the same function so both engines capture the same evidence. Owner and date checks run only for movements with financial effect; space scope and uniqueness still run for all. `openingBasis` is renamed `currentBasis`; the anchor basis is still readable from `input.position.basis`.

### Asset quantity precision (F669)

The field stays: docs F-007 and data-model keep asset quantity precision separate from currency. `AssetDefinition` accepts 0 through 38 (the decimal digit limit) and gets `requireQuantity(_:)`. `AssetPositionInput` takes an `Asset`; its ID must equal the position asset ID. `AssetPositionRun` checks opening quantity, movement quantities, adjustment amounts and the final quantity while the asset is unchanged. Not enforced: lot and trade quantities inside the cost history (the reconciliation with the holding quantity covers the total) and quantities after a conversion (the target definition is not supplied). Both limits are named in the spec and the docs.

### Cash links and reconciliation (G-capital-assets-6, G-capital-assets-7)

Alternative: a new engine that composes holdings and lots. Rejected as speculative; the review states no engine composes both today. Decision: an internal `CapitalCashLink` validator used by both inputs. `AssetPositionInput` gains optional `events: [LedgerEvent]` and `accountUnits: [AccountUnit]`; `CostBasisRecords` gains `accountUnits`. A movement cash event needs an event in `events` that is effective, dated like the movement, with an outward cash movement for an acquisition and an inward one for a disposal; transfers state none. A set `AssetPosition.account` needs each checked cash movement to resolve through `accountUnits` to that account; a unit that cannot be found is a missing reference. A stated settlement account is not added (no requirement). A public `CapitalReconciliation.requireMatching(holding:history:)` throws `conflict` when positions, dates or quantities differ; `CostBasisHistory` gains `asOf`.

### Captured account movements (F291)

`CapitalArithmetic.inputs(_ events:)` adds one record per `AccountMovement` with an `.money` amount value. Trade and debt calculations that already capture events then retain the decisive records; existing evidence tests that count inputs are updated.

### Cost history validity (F257, F283, F267, F272, G-capital-assets-14, F273, G-capital-assets-2)

Currency: the set of currencies over effective lots with cost, effective trade gross and the position cost; more than one fails with `currencyMismatch`; none uses the context currency. The set is order independent. Alternative: carry the currency in `CostBasisRecords`; rejected to avoid a new required field when the data already states it. Cutoff filtering: `validateAcquisitions`, `CostTradeActualValidation` and the disposal date checks skip trades and lots dated after the cutoff; link existence and scope checks stay global. The cutoff before anchor error becomes `outOfRange("history opening date")`. Lot costs: known sum must not exceed gross plus fees; equality when all are known. Opening cost at the anchor follows the same shape against the position cost. Actual disposal rows are summed per lot (first-seen order) before the policy comparison and before use as selected lots.

### Corporate action chain and replacement lots (G-capital-assets-8, G-capital-assets-1, F281)

Alternative for G-8: derive `initialAsset` from the earliest conversion. Rejected: a position anchored after a conversion would then replay it. Decision: keep the field, state its contract (the asset of the lots when they were acquired), and fail on any effective action up to the cutoff that is not on the chain. Skipping an action on an empty inventory fixes G-1 without a gap, since nothing is lost; the conversion still moves the asset. For F281, `corporateAction` rejects a trashed action, replacement lots dated after the action, and a changed acquisition date for a reused lot ID; history validation rejects `corporateLots` entries for split and distribution actions. New lot IDs with acquisition on or before the action date stay allowed because reviewed data may legitimately re-lot.

### Disposal replay and average cost (G-capital-assets-4, F255)

`dispose` checks the inventory evidence for the trade reference and throws `invalidValue("trade already disposed")`. This uses data the inventory already carries. For an undefined average, untouched lots keep their cost and touched lots become unknown; this is the smallest change that stops discarding known data without inventing an attribution. The spec text in `docs/remaining-financial-calculations.md` is clarified (average of known basis applies only when every positive lot is known).

### Net worth, allocation, valuation (F278, F263, G-capital-assets-9)

Net worth: after the loop, `missing.subtract(resolved.keys)`. Allocation: `evaluate` takes a required `unpriced: [ScopedReference<Asset>]` argument (callers collect assets whose `ValuationEngine` result has no value). A target without a supplied valuation or a listed unpriced asset gives the gap "missing portfolio valuation" and a nil value. The argument has no default so a caller cannot skip it by accident. Valuation: when quantity times ownership is zero, `AssetValuation.quote` becomes optional and the result is zero in the reporting currency with no gap. Alternative (document that callers omit closed positions) rejected because it leaves a false gap one call away.

### Remove ValuationInput (G-capital-assets-12)

The record has no reader and no persistence path. The doc row for valuation is corrected to name the actual places: ownership in the position, quote priority in the policy, rate in the context. `RecordFamilyCoverage` and its test lose one entry.

### Cost history cost (F282)

Group trades and actions by date and disposals by trade ID once in `CostBasisHistoryState`. Empty lots stay in the inventory: a closed lot is evidence and the inventory type exposes them today. Input revisions are appended without a second dedupe pass because each lot and trade is appended once (a characterization test records this). The validation steps build ID-keyed dictionaries and a lot index per acquisition trade once (`CostBasisRecordIndex`) instead of scanning the arrays per record. Pruning closed lots is deferred by design, so each disposal still rebuilds an inventory of every lot and F282 is partly addressed. This task is behavior preserving: its test is written first and passes before and after; the check is the unchanged result of a large shuffled history plus the elapsed time noted in evidence.

### Test-gap groups (F827, F793, F830, F792, F791, F797, F798, G-capital-assets-13)

Tests derive expected values from the docs, by hand, not from the code under test: day-count values are worked from the 30/360 rules (for example 2026-01-31 to 2026-03-31 is 60/360 under ISDA, E and U); allocation and fee cases use whole numbers. Uncertain G-capital-assets-13: no documented rule forbids ownership 0 or a zero-quantity position with a cost, and no wrong amount results, so tests pin the accepted behavior and no source changes. If a test shows a wrong amount, the fix goes in the same group.

## Risks / Trade-offs

- Breaking API changes touch many test call sites → one mechanical commit per shape change, suite green before behavior work.
- Failing on same-day non-commuting actions rejects data that a user may enter → the error names the rule; a later product decision can add an explicit order field.
- Cutoff-filtered validation could hide a bad future record until its date → fail-closed errors appear when the cutoff reaches the record; accepted, listed in the spec.
- Average policy pro rata on a holding assumes the policy name means pooled basis → matches `docs/domain-model.md` (FIFO, average, selected lots); other policies stay unknown.

## Open Questions

None that block implementation. A stated settlement account for trade cash and an explicit same-day order field for corporate actions can be added when a product requirement exists.
