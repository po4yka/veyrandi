# Evidence

Record each behavior test with its real command and observed red and green result. TDD is not applicable to dead-code removal and documentation-only items; note the check used instead.

| issue | test | command | red | green |
| --- | --- | --- | --- | --- |
| F827 | AssetHoldingTests: disposal, transfer in and out, oversale, basis cap, conversion treatments | `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter AssetHoldingTests` | test-only group, no red: all 5 tests pass on current code (distribution and quantity adjustment cases land with F252 and F251) | 5 tests green |
| F252 | HoldingCorporateActionTests.quantityAdjustmentChangesOnlyTheNamedPosition; CostBasisHistoryTests.quantityAdjustmentForAnotherPositionDoesNotChangeTheHistory | `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter 'HoldingCorporateActionTests\|CostBasisHistoryTests'` | other position changed to 4 and the history threw missingReference("reviewed corporate lot basis") | both pass with the position-bound adjustment |
| G-capital-assets-5 | HoldingCorporateActionTests.distributionScalesPerUnitAmountByQuantityAndOwnership; distributionIgnoresSameDayAcquisitionAndZeroQuantity | same command | the undated unscaled amount 0.40 was reported and a distribution on zero quantity was reported | per-unit 0.40 on 10 units at ownership 0.5 gives one dated value 2; none at zero or same-day quantity |
