# Evidence

TDD applies to every task group. Record the actual command, test name and result for each issue. A test that is expected green for an uncertain issue records that result in both columns.

| issue | test | command | red | green |
| --- | --- | --- | --- | --- |
| F454 | futureForeignSettlementWithoutEvidenceKeepsVarianceAvailable, currentForeignSettlementWithoutEvidenceAddsOneGap | `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter 'PlanActualDepositEvidenceTests'` | gap, variance and unpaid cash unavailable for a future settlement (3 issues) | passes; the current case keeps one gap |
| F456 | inputSizeIsBounded(linkCount:) in PlanActualDepositEvidenceTests, inputSizeIsBounded(costCount:) in PlanCompletionSizeTests | `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter 'PlanActualDepositEvidenceTests'` | 10,001 records accepted, no error thrown | 10,001 throws outOfRange(plan calculation size), 10,000 accepted |
| F422 | nonTerminatingInverseConversionMatchesTheQuantizedDeclaredAmount, declaredAmountAboveTheQuantizedConversionIsRejected | `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter 'PlanActualDepositEvidenceTests'` | declared 33.33 threw invalidValue(deposit settlement evidence) | 33.33 passes with exposure 66.67, 33.34 is rejected |
| F421 | trashedSettlementWithTrashedExposureAndReturnEventDoesNotThrow | `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter 'PlanActualDepositEvidenceTests'` | threw missingReference(deposit settlement) | does not throw, refunded is zero |
| F459 | firstDefectBelongsToTheSmallerActualIdentifier(index:) with 24 generated identifier pairs | `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter 'PlanActualDepositEvidenceTests'` | wrong defect thrown for several of the 24 cases | all 24 cases throw the defect of the smaller identifier |
| F424 | activeLinkToTrashedCostThrowsInvalidState, linkToUnselectedVariantCostAddsAGapNamingTheLink, linkToSelectedCostAddsNoGap | `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter 'PlanActualLinkCostTests|PlanActualCommitmentTests'` | no error for a trashed cost, no gap for an unselected variant cost | invalidState thrown, one gap names the link, variance and unpaid cash unavailable |
| F449 | trashedPlanWithPayableCommitmentReturnsNoValue | `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter 'PlanActualLinkCostTests|PlanActualCommitmentTests'` | threw missingReference(commitment plan) | returns no value with the inactive plan gap |
