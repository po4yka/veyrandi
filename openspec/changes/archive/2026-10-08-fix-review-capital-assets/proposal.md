# Proposal

## Why

A code review of the capital assets area (asset holdings, cost basis and history, disposals, corporate actions, valuation, allocation and net worth in VeyrandiCore) produced 42 findings. Forty-one are confirmed and one is uncertain. The most serious ones show that holdings and cost history process same-day movements in random UUID order, so a same-day buy and sell can fail with a false oversale, and that corporate actions are bound to an asset, not to a position, so a quantity adjustment or distribution reaches every position of that asset. Other findings show known basis dropped without need, unvalidated side maps and cash links, unreachable or future records that abort a cost history, a currency inferred from array order, false coverage gaps in net worth and allocation, and many branches of the stated calculation contract that have no test.

## What Changes

- Define one deterministic same-day order for holdings and cost history: increases before decreases, then ID only as the last tiebreak. A date with more than one quantity-changing corporate action for one position fails. (F247, F246)
- Bind a quantity adjustment to one position and make a distribution a per-unit amount. A holding emits dated distribution values scaled by the quantity held at the start of the day and by ownership. A zero quantity emits none. **BREAKING**: `CorporateActionKind.quantityAdjustment` gains a position, and `distribution(amount:)` becomes `distribution(perUnit:)`. `AssetHolding.distributions` becomes dated exact values. (F252, G-capital-assets-5)
- Remove the increase-only `AssetMovementKind.corporateAdjustment`. **BREAKING**: use a quantity adjustment action. (F275)
- Fix holding basis rules: validate supplied cost units and currency up front, remove the basis of a position that reaches zero quantity without a gap, reduce basis pro rata for an average-cost position when no cost is supplied, and require an explicit basis treatment for a quantity adjustment decrease. An adjustment increase on an empty position adopts the supplied cost. (F250, F249, F248, F251)
- Validate the side maps of a holding input against the movements and actions of that input, and capture the supplied cost and treatment values as evidence. Validate owner and date only for movements with financial effect. Rename `AssetHolding.openingBasis` to `currentBasis`. **BREAKING**. (G-capital-assets-10, F253, F268)
- Enforce asset quantity precision in a holding: the holding input carries the asset definition. Bound the precision to 0 through 38. **BREAKING**: `AssetPositionInput` takes an `Asset`. (F669)
- Validate a movement cash event and the trade cash accounts when supplied, and reconcile the holding quantity with the cost history quantity. (G-capital-assets-6, G-capital-assets-7)
- Capture account movements in event evidence. (F291)
- Make cost history robust: infer one inventory currency from effective records and reject mixed currencies, validate only records dated on or before the cutoff, use a range error for a cutoff before the anchor, reject an active lot linked to a trashed buy trade, reconcile known lot costs with trade cost and with the opening position cost, and aggregate several actual disposal rows for one lot. (F257, F283, F267, F272, G-capital-assets-14, F273, G-capital-assets-2)
- Make corporate actions in cost history well defined: every effective action must lie on the conversion chain of the initial asset, an action on an empty inventory is skipped while a conversion still advances the asset, reviewed replacement lots keep acquisition dates, and reviewed lots for a split or distribution fail. (G-capital-assets-8, G-capital-assets-1, F281)
- Reject a second disposal of the same trade against an inventory. Keep known cost of lots that an average disposal did not touch. (G-capital-assets-4, F255)
- Net worth: an identity that resolved in one representation is not reported missing. Allocation: a target asset with no valuation, or a listed unpriced holding, gives a gap and no weights. Valuation: a zero owned quantity values to zero without a quote. (F278, F263, G-capital-assets-9)
- Delete the unused `ValuationInput` record and align the docs and record-family list. **BREAKING**. (G-capital-assets-12)
- Group the history lookups by date and trade ID instead of repeated linear scans. (F282)
- Document that split and conversion ratios are exact decimals and that a reverse split with a non-terminating ratio uses a quantity adjustment with an explicit basis treatment. (F280)
- Add the missing public-boundary tests: holding paths, day-count conventions, corporate lot adjustments, cost disposal guards, fee treatment, allocation numbers and valuation quote selection. Pin the accepted zero-ownership and zero-quantity position inputs. (F827, F793, F830, F792, F791, F797, F798, G-capital-assets-13)

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `capital-life-models`: ADDED requirements for deterministic same-day order, position-bound corporate actions and per-unit distributions, holding basis through movements, quantity adjustment basis treatment, validated holding side inputs, asset quantity precision, validated cash links and reconciliation, captured account movements, cost history record validity, cost history corporate action chain, one disposal per trade and actual disposal rows, average disposal with an unknown lot cost, net worth identity coverage, allocation coverage and zero-quantity valuation. No existing requirement text changes.

## Impact

Sources in `Sources/VeyrandiCore/Domain/Capital/` (all files except Debt, Deposit and Installment) and tests in `Tests/VeyrandiCoreTests/Capital/`. One mechanical edit outside the owned directory: remove `ValuationInput` from `Sources/VeyrandiCore/Domain/Integration/RecordFamilyCoverage.swift` and from the test that lists it. Docs: `docs/remaining-financial-calculations.md`, `docs/domain-model.md`, `docs/data-model.md` and `docs/business-models.md`. No new production dependency, target, migration or compatibility path. The app is unpublished, so each breaking API change updates every call site in the same commit. No other area calls these APIs (checked with `rg`).

Not changed here: pruning of empty lots from the cost inventory (the closed lot stays as evidence), enforcement of quantity precision inside the cost history (the reconciliation with the holding covers it), and the precision of the asset that a conversion creates (the target asset definition is not part of the input). The design records each choice.
