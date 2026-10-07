# Evidence

Record each behavior test with its real command and observed red and green result. TDD is not applicable to dead-code removal and documentation-only items; note the check used instead.

| issue | test | command | red | green |
| --- | --- | --- | --- | --- |
| F827 | AssetHoldingTests: disposal, transfer in and out, oversale, basis cap, conversion treatments | `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter AssetHoldingTests` | test-only group, no red: all 5 tests pass on current code (distribution and quantity adjustment cases land with F252 and F251) | 5 tests green |
| F252 | HoldingCorporateActionTests.quantityAdjustmentChangesOnlyTheNamedPosition; CostBasisHistoryTests.quantityAdjustmentForAnotherPositionDoesNotChangeTheHistory | `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter 'HoldingCorporateActionTests\|CostBasisHistoryTests'` | other position changed to 4 and the history threw missingReference("reviewed corporate lot basis") | both pass with the position-bound adjustment |
| G-capital-assets-5 | HoldingCorporateActionTests.distributionScalesPerUnitAmountByQuantityAndOwnership; distributionIgnoresSameDayAcquisitionAndZeroQuantity | same command | the undated unscaled amount 0.40 was reported and a distribution on zero quantity was reported | per-unit 0.40 on 10 units at ownership 0.5 gives one dated value 2; none at zero or same-day quantity |
| F247 | HoldingSameDayOrderTests (acquisition and disposal in both ID orders; split with acquisition in both orders; split plus quantity adjustment) | `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter HoldingSameDayOrderTests` | disposal-sorts-first threw outOfRange("holding oversale"); split plus adjustment on one date did not throw | all 3 tests (5 cases) green; split 2-for-1 on 2 plus acquisition 3 gives 7 |
