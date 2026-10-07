# Tasks

Groups follow the issue order of `capital-assets.json`. Each behavior group has a failing-test task, then a fix task; a test-gap group has one test task. Record real red and green results in evidence.md. All commands run in the `fix-capital-assets` worktree. Do the shape-change fix tasks first (4.2, 12.2, 2.2, 8.2, 9.2, 15.2, 42.2) as described in design.md, then the rest in any order; write each test red against the final API. Test files are `Tests/VeyrandiCoreTests/Capital/AssetHoldingTests.swift` (holding), `CostBasisHistoryTests.swift` and `CostBasisHistoryValidationTests.swift` (history), `CostBasisCalculationTests.swift`, `CorporateLotAdjustmentTests.swift`, `AssetValuationCalculationTests.swift` and `NetWorthCalculationTests.swift`.

## 1. F827 AssetPositionRun paths untested

- [x] 1.1 Add holding tests for disposal and transfer in and out with supplied costs, oversale, the movement basis cap, each `CorporateBasisTreatment` on a conversion, a quantity adjustment increase with cost, and a distribution. Expected values are worked by hand from the docs. Most pass on current code; record which are red (this group is test-only, later groups add the new-rule tests).

## 2. F252 Corporate actions are asset-level

- [x] 2.1 Add tests: two positions of one asset where an adjustment names position A and only A changes; a per-unit distribution on a zero-quantity position gives none. Red.
- [x] 2.2 Make `quantityAdjustment` carry a position, skip adjustments for other positions in holding and history, update call sites and `docs/data-model.md` wording if it mentions the old shape. Check: focused holding and history tests.

## 3. F247 Same-day holding order

- [x] 3.1 Add parameterized tests with fixed UUIDs in both orders: acquisition 5 then disposal 5 on a zero position; split 2-for-1 with acquisition 3 on quantity 2 gives 7; split plus quantity adjustment on one date fails. Red.
- [x] 3.2 Implement the order in `AssetHoldingState.reduce`: actions, increases, decreases, ID last; reject two quantity-changing actions per position and date. Update `docs/remaining-financial-calculations.md` (Holdings section) with the same-day rule.

## 4. F275 corporateAdjustment movement kind

- [x] 4.1 Add a test that a quantity reduction from a corporate event is expressed with a quantity adjustment decrease (quantity 9, decrease 6, result 3) and `rg corporateAdjustment Sources Tests` finds nothing after the fix. The kind removal is compile-checked; no red state exists beyond the compile error.
- [x] 4.2 Delete `AssetMovementKind.corporateAdjustment` and its branch; update `docs/business-models.md` inventory row. Check: `swift build --build-tests`.

## 5. F250 First-acquisition cost validation

- [x] 5.1 Add tests: movement cost with a scalar unit, in EUR on a USD position, and a mixed-currency pair of costs each fail on an empty-position acquisition. Red.
- [x] 5.2 Add the up-front cost validation (money unit, non-negative, one currency with the position cost) in `AssetPositionRun`. Check: focused holding tests.

## 6. F249 Full disposal basis

- [x] 6.1 Add tests: disposal to zero without cost gives basis 0 and no gap; with cost 60 against basis 100 fails; a later acquisition with cost sets the new basis. Red.
- [x] 6.2 Zero-quantity branch in `AssetHoldingState`: remove the whole basis, no gap, reject a differing supplied cost.

## 7. F248 Known basis dropped on decrease

- [x] 7.1 Add tests: average policy, quantity 4, basis 100, disposal 1 gives basis 75; FIFO policy gives unknown basis and the gap; transfer out follows the same rule. Red for average.
- [x] 7.2 Consult `PositionBasis.costPolicy` in `AssetHoldingState`: average reduces pro rata, other policies keep the gap.

## 8. G-capital-assets-5 Distribution amount

- [x] 8.1 Add tests: per-unit 0.40 on quantity 10 with ownership 0.5 gives one dated value 2; a same-day acquisition is not counted; zero quantity gives none. Red.
- [x] 8.2 Change to `distribution(perUnit:)`, add `HoldingDistribution` (date and exact money value), compute from the start-of-day quantity and ownership. Update call sites and the distributions sentence in `docs/remaining-financial-calculations.md` and `docs/domain-model.md`.

## 9. F251 quantityAdjustment basis treatment

- [x] 9.1 Add tests: decrease 6 from 9 with basis 90 and preserve gives 3 and 90; fraction and replacement variants; no treatment gives unknown basis and "unknown adjustment basis"; increase on an empty position with cost 30 gives basis 30. Red for the last two.
- [x] 9.2 Rename `conversionBasis` to `basisTreatments`, route quantity adjustment decreases through the treatment switch, and let an increase on an empty position adopt the supplied cost. Update call sites.

## 10. F280 Split ratios limited to finite decimals

- [x] 10.1 (passes on current code; no red) Add tests: ratio 0.5 on quantity 3 gives 1.5 with unchanged basis; ratio 0.33333333333333333333333333333333333333 (38 digits) on quantity 9 fails with a precision loss; the reverse split through a quantity adjustment decrease works (see 9.1). Passes today; record that.
- [x] 10.2 Document in `docs/remaining-financial-calculations.md` that ratios are exact decimals and that a non-terminating reverse split uses a quantity adjustment with a basis treatment. No source change.

## 11. G-capital-assets-10 Side maps not validated or captured

- [x] 11.1 Add tests: a movement cost keyed by an unknown ID, an adjustment cost keyed by a decrease, a treatment keyed by an unrelated action each fail with an invalid value; two evaluations that differ in one supplied cost have different `context.inputs`. Red.
- [x] 11.2 Add the key validation and one shared internal builder of holding input evidence used by `AssetPositionRun` and `ValuationEngine`.

## 12. F268 openingBasis naming

- [x] 12.1 Add a test that after a disposal the holding exposes the reduced basis as `currentBasis`, and the anchor basis is still `input.position.basis.cost`. Red: compile error.
- [x] 12.2 Rename `AssetHolding.openingBasis` to `currentBasis` and update call sites and tests.

## 13. F253 Trashed movements fail evaluation

- [x] 13.1 Add tests: a trashed movement dated before the anchor and a trashed movement of another position do not fail; an effective one still fails. Red for the trashed cases.
- [x] 13.2 Apply owner and date checks only to movements with financial effect in `AssetPositionRun`.

## 14. G-capital-assets-6 Cash event and reconciliation

- [x] 14.1 Add tests: missing cash event, wrong date, wrong direction, a transfer with a cash event each fail; a valid event passes; `CapitalReconciliation.requireMatching` fails with a conflict for holding quantity 3 against history quantity 2 and passes when equal. Red.
- [x] 14.2 Add `events` and `accountUnits` to the holding input, the shared cash link validator, `CostBasisHistory.asOf` and `CapitalReconciliation`. Update `docs/data-model.md` Investments row (cash link validated, reconciliation).

## 15. F669 quantityPrecision never enforced

- [x] 15.1 Add tests: precision 0 rejects an acquisition of 0.5; precision 2 accepts 0.25; a split to 4.5 on precision 0 fails; precision 39 fails at creation; a mismatched asset ID fails. Red.
- [x] 15.2 Bound `AssetDefinition` precision to 0 through 38, add `requireQuantity`, give `AssetPositionInput` an `Asset` and enforce it in `AssetPositionRun`. Update call sites, the fixture and `docs/data-model.md`.

## 16. G-capital-assets-13 Ownership 0 and zero-quantity cost (uncertain)

- [x] 16.1 (not reproduced: both tests pass on current code) Write tests first that pin the accepted behavior: ownership 0 values to a complete zero (see 40.1); a zero-quantity position with cost 50 keeps basis 50 until a later acquisition with cost 30 sets basis 30. Fix only if a test shows a wrong amount; none is expected, so no fix task. Record the result in evidence.md.

## 17. F291 Event evidence omits account movements

- [x] 17.1 Add a test through a debt or trade calculation: changing an account movement revision or amount changes `context.inputs`. Red.
- [x] 17.2 Add one input record per `AccountMovement` (amount value) in `CapitalArithmetic.inputs(_ events:)`; update tests that count inputs.

## 18. F793 Day-count conventions untested

- [x] 18.1 Add a table-driven `CapitalDayCount.yearFraction` test with hand-worked values: ACT/365 2024-01-01 to 2025-01-01 is 366/365; ACT/360 2026-01-01 to 2026-04-01 is 90/360; leap 2024-02-28 to 2024-03-01 is 2 days, non-leap 2025 is 1 day; 30U 2026-01-31 to 2026-03-31 is 60/360; 30U 2025-02-28 to 2025-03-31 is 30/360; 30U 2025-02-28 to 2026-02-28 is 1; ISDA with start day 30 and 31 to a day 31 end is 60/360 and with start day 15 is 76/360; E360 2026-01-31 to 2026-03-31 is 60/360. Test-only; fix any case that is red in the same group.

## 19. F830 Corporate lot adjustment untested

- [x] 19.1 Add `CorporateLotAdjustmentTests`: wrong replacement quantity, wrong total cost per treatment, `.fraction`, `.replacement(nil)`, `.unknown`, quantity adjustment decrease past zero, distribution rejection, missing reviewed adjustment in history. Test-only.

## 20. F281 Reviewed replacement lots

- [x] 20.1 Add tests: a replacement lot acquired after the action date fails; a reused lot ID with a changed acquisition date fails; a reviewed adjustment for a split action fails; a trashed action fails. Red.
- [x] 20.2 Add the checks in `CostBasisEngine.corporateAction` and the history validation.

## 21. G-capital-assets-4 Same trade disposed twice

- [x] 21.1 Add a test: `dispose` the same sell trade twice against the returned inventory; the second call fails with an invalid value. Red.
- [x] 21.2 Check the inventory evidence for the trade reference in `CostBasisEngine.dispose`.

## 22. F257 History currency inference

- [x] 22.1 Add tests: a trashed EUR lot listed before live USD lots succeeds in USD for both orders; live USD and EUR lots fail with a currency mismatch. Red.
- [x] 22.2 Derive the currency from effective lots, effective trades and the position cost in `CostBasisHistoryState`.

## 23. F282 Quadratic history work

- [x] 23.1 Add a characterization test: 400 buy and sell pairs in shuffled array order give the same inventory and realized results as sorted order, and each lot and trade reference appears once in the inputs. Passes before the change; note the elapsed time in evidence.md (no red state: behavior-preserving).
- [x] 23.2 Group actions, trades and lots by date and disposals by trade ID once. Check: the test and the history tests pass.

## 24. F246 Same-day history order

- [x] 24.1 Add tests: sell trade ID sorts before a same-day buy and the sell draws from the new lot; average cost does not depend on ID order. Red.
- [x] 24.2 Process buys before sells inside one date, ID inside each group; reject two quantity-changing actions per position and date; update `docs/remaining-financial-calculations.md`.

## 25. F273 Opening cost reconciliation

- [x] 25.1 Add tests: position cost 100 with a lot cost 250 fails; position cost 100 with unknown lot costs passes with the gap; known lot costs above the position cost fail. Red for the first and third.
- [x] 25.2 Compare known opening lot costs with the position cost at the anchor.

## 26. G-capital-assets-2 Multiple actual disposal rows

- [x] 26.1 Add a test: rows of 2 and 3 for one lot and one FIFO sale of 5 succeed with one allocation of 5. Red.
- [x] 26.2 Sum actual rows per lot before comparison and as selected lots.

## 27. G-capital-assets-8 Unmatched corporate actions

- [x] 27.1 Add tests: an effective split on an unrelated asset fails; a conversion chain A to B to C with actions in order succeeds; the `initialAsset` contract is documented. Red for the first.
- [x] 27.2 Validate the chain in `CostBasisHistoryValidation` for effective actions up to the cutoff; document `initialAsset` in the type and in `docs/remaining-financial-calculations.md`.

## 28. G-capital-assets-1 Actions before the position existed

- [x] 28.1 Add tests: a conversion dated before any lot is skipped for quantity and moves the asset, and a later split of the new asset applies; a quantity adjustment before any lot is skipped. Red.
- [x] 28.2 Skip conversion and quantity adjustment on an inventory without positive quantity in `CostBasisHistoryState.apply`; the conversion still advances the asset.

## 29. F267 Cutoff before anchor error

- [x] 29.1 Add a test: cutoff before the anchor fails with `outOfRange`. Red (it throws `conflict`).
- [x] 29.2 Change the error in `CostBasisHistoryValidation`.

## 30. F272 Lot of a trashed buy trade

- [x] 30.1 Add a test: an active post-anchor lot linked to a trashed buy trade fails with an invalid value. Red.
- [x] 30.2 Require the linked trade to have financial effect when the lot does, in `validateAcquisitions`.

## 31. G-capital-assets-14 Acquisition cost reconciliation

- [x] 31.1 Add tests: gross 100, fee 1, lot costs 70, 40 and unknown fails; costs 50, 20 and unknown pass with the gap; all known and equal pass. Red for the first.
- [x] 31.2 Compare the sum of known costs when any is known; equality when all are known.

## 32. F792 Disposal guards untested

- [x] 32.1 Add tests with exact errors: inventory oversale, selected lot quantity, duplicate selected lot, selected lot cap, unexpected selected lots under FIFO, split ratio zero, same-day FIFO tie by lot ID, and remaining lot costs after an average disposal. Test-only.

## 33. F255 Average disposal with unknown lot cost

- [x] 33.1 Add the lots A, B, C scenario of the spec: after selling 4 units, C keeps cost 40, A and B are unknown, disposed basis and gain are unknown. Red (C becomes unknown).
- [x] 33.2 Keep the cost of untouched lots when the average is undefined in `CostDisposalState.reduce`. Clarify the average sentence in `docs/remaining-financial-calculations.md`.

## 34. F791 Fee treatment untested

- [x] 34.1 Add FIFO, average and selected-lot cases with a nonzero sale fee that assert `netProceeds` and `realizedGain` (hand-worked: proceeds 150, fee 3, basis 100 gives net 147, gain 47), an `acquisitionCost` test with fees, and a buy-then-sell round trip. Test-only.

## 35. F283 Future records break an as-of calculation

- [x] 35.1 Add tests: a buy trade dated after the cutoff with no lots and a trade with no cash event do not fail an earlier cutoff; the same records fail at a later cutoff. Red for the earlier cutoff.
- [x] 35.2 Pass the cutoff into acquisition, trade-actual and disposal-date validation and skip later records; keep link and scope checks global.

## 36. G-capital-assets-7 Trade cash account

- [x] 36.1 (the fix landed with 14.2; the account-skip and missing-unit cases are new and pass) Add tests: position account A with trade cash on account B fails; on account A passes; no position account skips the check; a missing account unit fails with a missing reference. Red for the first.
- [x] 36.2 Add `accountUnits` to `CostBasisRecords` and use the shared cash link validator in `CostTradeActualValidation`.

## 37. F278 Net worth identity both resolved and missing

- [x] 37.1 Add a test: "card" signed cash with unknown value plus liability 30 gives total -30 and no gap for "card". Red.
- [x] 37.2 Remove resolved identities from `missing` after the loop in `NetWorthEngine`.

## 38. F797 Allocation numbers untested

- [x] 38.1 Add tests: two assets with unequal targets assert weight, difference and rebalance value per line; zero total gives a gap; a negative value throws; targets not summing to one throw. Test-only, hand-worked (values 60 and 40 with targets 0.5 and 0.5 give weights 0.6 and 0.4, differences 0.1 and -0.1, rebalance -10 and 10).

## 39. F263 Unpriced holdings in allocation

- [x] 39.1 Add tests: target Y without a valuation gives a gap and no value; a listed unpriced asset gives a gap; a fully priced allocation is unchanged. Red.
- [x] 39.2 Add the required `unpriced` argument and the target check to `PortfolioAllocationEngine`; update call sites.

## 40. G-capital-assets-9 Zero-quantity valuation

- [x] 40.1 Add tests: quantity 0 without quotes and quantity 5 with ownership 0 give a complete zero valuation with no gap and no quote. Red.
- [x] 40.2 Make `AssetValuation.quote` optional and short-circuit a zero owned quantity in `ValuationEngine`; update call sites.

## 41. F798 Valuation selection untested

- [x] 41.1 Add multi-quote tests: manual over provider, `manualFirst` false, explicit quote, newer financial date wins, same-date conflicting price throws, expired quote, future-dated quote ignored, EUR to USD valuation with a captured rate feeding net worth. Rename the misleading future-quote test. Test-only.

## 42. G-capital-assets-12 Dead ValuationInput

- [x] 42.1 Confirm with `rg ValuationInput Sources Tests docs` that only the declaration, `RecordFamilyCoverage`, one test and two docs mention it. TDD is not applicable to dead-code removal; the build is the check.
- [x] 42.2 Delete the type, its coverage entry and test case, and correct the rows in `docs/data-model.md` and `docs/business-models.md`. Check: `swift build --build-tests` and the record family coverage test pass.

## 43. Independent review corrections

- [x] 43.1 G-capital-assets-1: add tests for a reviewed quantity adjustment increase and decrease on an empty position and keep the unreviewed one skipped. Red for the first two. In `CostBasisHistoryState.apply`, skip a conversion without positive quantity, and an adjustment without a reviewed lot selection.
- [x] 43.2 G-capital-assets-8: add tests with the distribution ID sorting before and after the conversion ID in the validation and in the holding, and a distribution of the new asset on the conversion date. Red. Check every action of one date against the asset held at the start of the date in `validateActions` and in `AssetHoldingState`.
- [x] 43.3 F282: build `CostBasisRecordIndex` once and use it in `validateDisposals`, `validateAcquisitions`, `validateCorporateLots` and `CostTradeActualValidation`. Behavior preserving, so the large-record test stays the check. Closed-lot pruning is deferred by design, so F282 is partly addressed.
- [x] 43.4 F280: the limit stays. Ratios are `ExactDecimal`, so a non-terminating ratio fails closed and a reverse split uses a quantity adjustment decrease. A rational ratio type (numerator and denominator) is the long-term option and is not delivered here.
- [x] 43.5 Commit messages: reword the two subjects over 72 characters and give the three style commits a body, on this unpushed branch only.

## 44. Final checks

- [ ] 44.1 Run the full `swift test --jobs 3 -Xswiftc -warnings-as-errors` and record the totals in evidence.md.
- [ ] 44.2 Run `./tools/lint.sh` after formatting changed Swift files with `xcrun swift-format format -i`.
- [ ] 44.3 Run `./tools/openspec.sh validate fix-review-capital-assets --strict --no-interactive` and `git diff --check`.
