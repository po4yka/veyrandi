# Tasks

Groups follow the issue order of the review file. Each behavior group has a failing-test task, then a fix task; record the real red and green results in evidence.md. All commands run in the `fix-life` worktree. New tests go in `Tests/VeyrandiCoreTests/FinancialCalculations/` as `BillReviewTests.swift` (groups 1 to 11), `BusinessReviewTests.swift` (groups 13 to 15), `HabitReviewTests.swift` (groups 20 to 26) and `WorkPayReviewTests.swift` (groups 31 to 34), and in `Tests/VeyrandiCoreTests/Life/` as `LifeRecordReviewTests.swift` (groups 12, 16 to 19, 27 and 29). Source paths are under `Sources/VeyrandiCore/Domain/Life/`. Do groups 5 to 8 in that order, then 9 to 11. Write each group's tests first, observe them red, then fix. A focused run uses `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter '<suite>'`.

## 1. F490 Future bill actual

- [x] 1.1 Add a test: a bill whose expense actual is dated after the cutoff returns no value and the gap `bill-future-actual`; an actual on the cutoff returns a summary. Red: `invalidState("future actual")` is thrown.
- [x] 1.2 In `BillCalculationValidation.validate` resolve the actual with `includeFuture: true`; in `bill()` return the value-less result with the gap when the financial date is after the cutoff. Check: focused bill suites pass.
- [x] 1.3 State the future-actual gap in `docs/remaining-financial-calculations.md`.

## 2. G-life-2 Bill portfolio receivable coverage

- [x] 2.1 Add tests: a Debt with principal 100 and an 80 share in each of two bills passes per bill and fails `LifeCalculationEngine.validateBillPortfolio` with `outOfRange("bill receivable coverage")`; shares of 40 and 60 pass; duplicate bill ids fail with a duplicate-identity error. Red: compile failure on the missing function.
- [x] 2.2 Add `validateBillPortfolio` with the receivable sum from design. Check: focused bill suites pass.

## 3. F818 Bill guard tests

- [x] 3.1 (dispute-above-share test is written with group 11 as `disputesAboveTheShareAreRejected` because it asserts the group 11 error; the sign guard is unreachable because the ledger rejects a positive expense movement, so the purpose and total cases cover the actual check) Add one negative test per guard with the exact error: settlement above the share (`outOfRange("bill share settlement")`), forgiven above the share, disputes above the share (`outOfRange("bill share dispute")`, written against group 11), an inactive bill (`invalidState("inactive bill")`), a bill actual whose purpose, sign or total differs (`invalidValue("bill actual cost")`), a share currency with no rate (gap `bill-rate:<code>`), and a settlement on a personal share (`invalidValue("bill settlement share")`).
- [x] 3.2 Check: all pass on the final code; a red case that no group plans is a new finding.

## 4. F470 Removed shares

- [x] 4.1 Add tests: a trashed share of another bill fails with `missingReference("split bill")`; an effective settlement of a trashed share of the same bill fails with `invalidValue("bill settlement share")`; a trashed settlement of a trashed share succeeds. Red: the first case passes the bill check today.
- [x] 4.2 Pass `read.shares` to `reconciledShares` in `validate`. Check: focused suites pass.
- [x] 4.3 Document the settlement-of-removed-share rule in `docs/remaining-financial-calculations.md`.

## 5. F469 Cross-bill actual claims (uncertain)

- [x] 5.1 Add a test: two bills each claim 60 of one repayment component of 100 and pass alone; `validateBillPortfolio` fails with `outOfRange("bill actual coverage")`; claims of 40 and 60 pass. Red: the portfolio validator ignores actual claims. If this test passes before the fix, stop and report that F469 does not reproduce.
- [x] 5.2 Sum `actualCaps` of all reads in `validateBillPortfolio` against the component limit. Check: focused suites pass.

## 6. G-life-1 Linked principal repayment actuals

- [x] 6.1 Add tests: a bill received settlement of 40 on a balanced receivable component (position -40, cash +40) is valid; 41 fails with `outOfRange("bill actual coverage")`; movements -40 and +30 fail with an invalid-value error; a business reimbursement of a balanced debtPrincipal component (-40, +40) is valid with a limit of 40. Red: `invalidValue("bill repayment actual")` and `invalidValue("business actual purpose")`.
- [x] 6.2 Change `DebtCalculationValidation.actualLimit` to take `direction` and `linkedAccount` and update its two Capital callers. Use it in `BillCalculationState.claimActual` (account of the share's receivable Debt) and `BusinessCalculationState.validatePurpose` (nil account). Check: focused bill, business and debt suites pass.
- [x] 6.3 Document the repayment shapes in `docs/remaining-financial-calculations.md`.

## 7. G-life-4 Missing conversion basis

- [x] 7.1 Add tests for bills and business: no rate for the pair, and a rate dated one day after the event, each fail with `missingReference("accepted conversion basis")`. Red: `currencyMismatch`.
- [x] 7.2 Map the nil conversion to the new error in `claimActual` and in the business `include`. Check: focused suites pass.

## 8. F482 Native claim quantization

- [x] 8.1 Add tests for bills and business: EUR component 32.07 at accepted rate 1.25 accepts a USD claim of 40.09 and rejects 40.10 with an out-of-range error; two claims of 20.05 and 20.04 (exact sum 32.072) are accepted. Red: 40.09 fails.
- [x] 8.2 Quantize the aggregate native claim to the component currency's minor units (half-even) before the cap comparison in both engines. Check: focused suites pass.
- [x] 8.3 Document the quantization in `docs/remaining-financial-calculations.md`.

## 9. F477 Row order

- [x] 9.1 Add a test: the same shares in two orders give equal `participants` arrays, sorted by participant id then share id. Red: the orders differ.
- [x] 9.2 Sort the shares in `BillCalculationState.result`. Check: focused suites pass.

## 10. F468 Reconciliation totals (uncertain)

- [x] 10.1 Add a test: personal 60, a share of 40 with 10 received and 10 forgiven; `personalCost 60`, `receivable 20`, `receivedTotal 10`, `forgivenTotal 10`, and the identity holds with an EUR bill converted to USD. Red: compile failure on the missing fields.
- [x] 10.2 Add `receivedTotal` and `forgivenTotal` to `BillSummary` and fill them in `result()`. Update the existing forgiveness test. Check: focused suites pass.
- [x] 10.3 Document the identity in `docs/remaining-financial-calculations.md`.

## 11. F481 Dispute bounds

- [x] 11.1 Add tests: share 100, dispute 100, received 50 gives outstanding 50 and disputed 50; two disputes of 60 on 100 fail with `outOfRange("bill share dispute")`; a dispute dated after the cutoff is ignored. Red: `outOfRange("bill share settlement")` for the first case.
- [x] 11.2 Replace the dispute guard in `summary()` with the share bound and `min(dispute, remaining)`. Check: focused suites pass.
- [x] 11.3 Document the dispute rule in `docs/domain-model.md`.

## 12. F480 Rate bounds

- [x] 12.1 Add tests in `LifeRecordReviewTests.swift`: manual tax rate 10 and 1.01 fail with `outOfRange("fraction")`; 0 and 1 succeed; the same for `ShoppingPricing.userTaxRate`. Red: 10 is accepted.
- [x] 12.2 Call `PlanningValidation.fraction` in `ManualTaxRule.init` and `ShoppingPricing.init`. Check: focused suites pass.

## 13. F471 Business client

- [x] 13.1 Add tests: a merchant-only counterparty fails with `invalidValue("business client role")`; a trashed client fails with `missingReference("business client")`; the client record is captured (it already is: `FinancialLedgerRead` captures every catalog counterparty, so this case is coverage only). Red: the first two succeed.
- [x] 13.2 Require effect and the client role in `BusinessCalculationState.include` and the counterparty capture exists already in `FinancialLedgerRead`. Check: focused suites pass.

## 14. F487 Negative net expense (uncertain)

- [x] 14.1 Add a test: income 100, expense 20, refund 50 gives expenses -30, the gap `business-net-negative-expense` and a positive-profit tax base of 100. Red: no gap and a base of 130. If the numbers already hold, stop and report that F487 does not reproduce.
- [x] 14.2 Add the gap and the `max(expenses, 0)` tax profit base in `BusinessCalculationState.result`. Check: focused suites pass.
- [x] 14.3 Document the refund rule in `docs/remaining-financial-calculations.md`.

## 15. F484 Tax rule coverage

- [x] 15.1 Add tests: a rule that ends before the period end returns the summary with tax zero and `business-tax-rule-not-effective`; a trashed rule is skipped with no gap; the rule record is captured. Red: `missingReference("effective user tax rule")`.
- [x] 15.2 Capture, skip and flag the rules in `result()` before `LifeCalculationEngine.tax`. Check: focused suites pass, `ManualTaxCalculationTests` included.

## 16. F492 Selection order and vintages

- [x] 16.1 Add tests: pointers with the same type and UUID in two spaces order the same for both input orders; vintages b, a, b are stored as a, b; an empty vintage fails. Red: order differs and vintages stay unsorted.
- [x] 16.2 Add the space to the sort key in `CalculationQuery` and validate, dedupe and sort in `CalculationDefinition`. Check: focused suites pass.

## 17. F479 Result and snapshot invariants

- [x] 17.1 Add tests: an unavailable value with an empty or different coverage reason fails; `makeSnapshot` with trashed metadata fails with `invalidState("snapshot metadata")`, and with a non-initial revision likewise. Red: both succeed.
- [x] 17.2 Validate the coverage reason in `CalculationResult.init` and the metadata in `CalculationEvaluation.makeSnapshot`. Check: focused suites pass, snapshot integration tests included.

## 18. F491 Duplicate context links

- [x] 18.1 Add tests: two effective apportioned links with one context and target (60, 40) fail `validateFullyApportioned`; a trashed duplicate is ignored; an empty set with available 0 is valid; an empty set with available 100 fails. Red: the duplicate passes.
- [x] 18.2 Rename `validateApportionedTotal` to `validateFullyApportioned`, update its call sites, and require unique contexts among effective links. Check: focused suites pass.

## 19. F841 Apportionment rules

- [x] 19.1 (test-gap: the tests pass on the current code) Add tests with two distinct contexts: shares 30 and 20 of 100 pass `ContextReportAllocation` (cap) and fail `validateFullyApportioned`; shares 60 and 40 pass both.
- [x] 19.2 Document the cap rule and the full-total rule in `docs/domain-model.md` and `docs/business-models.md`. Check: tests pass; no code change beyond group 18.

## 20. F463 Trashed off-slot occurrence

- [x] 20.1 Add tests: a trashed occurrence whose date a pause removed, and a trashed occurrence of another rule in the same space, do not fail the calculation; a foreign-space trashed occurrence still fails. Red: `missingReference("habit nominal slot")`.
- [x] 20.2 In `validateOccurrences` keep the space check for every occurrence and move the rule and slot checks after the effect guard. Check: focused suites pass, `LifeAuditRegressionTests` included.

## 21. F723 Occurrences outside the period (uncertain)

- [x] 21.1 Add tests: an effective occurrence after the period end is ignored; an effective occurrence on a paused date inside the period fails with `missingReference("habit nominal slot")`. Red: the first case throws. If it does not throw, stop and report that F723 does not reproduce.
- [x] 21.2 Skip effective occurrences whose slot is outside `history.period` in `validateOccurrences`. Check: focused suites pass.

## 22. G-life-9 Consumed link must be an expense

- [x] 22.1 Add tests: a consumed outcome that links an income-only event fails with `invalidValue("habit actual coverage")`; a link to an expense event and to a fee-only event succeeds. Red: the income link is accepted.
- [x] 22.2 Require an effective expense or fee component through `ReportFlow.kind`. Check: focused suites pass.

## 23. F461 Future slots

- [x] 23.1 Add a test: daily habit over March, cutoff March 10, slots 1 to 10 avoided: longest 10, current 10, unknown 0, upcoming 21, no `habit-future-slot` gap. Red: compile failure on `upcoming`, then current 0.
- [x] 23.2 Add `upcoming` to `HabitSummary` and count future slots in `include` without touching streak, unknown or gaps. Check: focused suites pass.

## 24. F485 Lookup indexes

- [x] 24.1 Add a characterization test with 5000 daily slots and 5000 consumed links; assert the exact counts. TDD is not applicable as red-green: record the run time before the change.
- [x] 24.2 Index occurrences by slot and events by id once. Record the run time after the change; the counts must be equal.

## 25. F462 Estimate gaps

- [x] 25.1 Add tests: no estimate and no baseline gives `habit-unknown-estimate`; an EUR estimate with no rate gives `habit-rate:EUR` and the slot counts as avoided. Red: both give `habit-unknown-estimate`.
- [x] 25.2 Split the guard in `include`. Check: focused suites pass.

## 26. F464 Baseline versions (uncertain)

- [x] 26.1 (not reproduced: the test is green on the current code) Add a test: an avoided occurrence with a stated estimate keeps it after the rule baseline changes, and the captured rule revision changes. Expected result: green. If it is red, stop and report.
- [x] 26.2 Clarify "dated rule versions" in `docs/domain-model.md` as record revisions plus occurrence estimates.

## 27. G-life-6 Unconsumed links (uncertain)

- [x] 27.1 (not reproduced: the tests pass on the current code) Add tests that a foreign-space `checkout`, `Job` income component, `OwnedItem` purchase and `WorkEstimate` link each fail creation with a scope error, if a test for it does not exist. Expected result: green.
- [x] 27.2 State in `docs/business-models.md` that these links are scope-checked only and that command validation owns existence. No code change.

## 28. F475 Shopping list items

- [x] 28.1 Add tests: an unlinked trashed item is ignored; an unlinked effective item fails with `missingReference("shopping list items")`; a linked item missing from the input fails; 10001 items fail with `outOfRange("shopping items")`; estimated items and gaps are ordered by item id. Red: the first and last cases.
- [x] 28.2 Replace the set-equality guard in `LifeCalculationEngine.shopping` and sort `selected` and `gaps`. Check: focused suites pass.

## 29. F845 Split bill tests

- [x] 29.1 Add tests in `SplitBillTests.swift`: shares summing to less than the total fail with `invalidValue("bill shares total")`; two effective shares of one participant fail with a duplicate-identity error; a share whose bill id differs fails with `missingReference("split bill")`. Check: all pass on current code; a red case is a new finding.

## 30. F493 Warranty days remaining

- [x] 30.1 Add a parameterized test over cutoffs start-1, start, expiry-1, expiry, expiry+1, no expiry and an inactive record, asserting status and days. Red: expiry+1 gives 0.
- [x] 30.2 Return nil days for an expired warranty in `WarrantyCalculationEngine`. Check: focused suites pass.

## 31. G-life-7 Overlapping shifts (uncertain)

- [x] 31.1 Add tests: shifts 08:00 to 12:00 and 11:00 to 15:00 of one job fail with `invalidValue("overlapping work shifts")`; 08:00 to 12:00 and 12:00 to 15:00 succeed; a trashed overlapping shift is ignored; shifts of different jobs are not compared. Red: the overlap is paid twice. If it throws today, stop and report.
- [x] 31.2 Add the overlap check to `LifeCalculationEngine.work`. Check: focused suites pass.
- [x] 31.3 Document the rule in `docs/remaining-financial-calculations.md`.

## 32. F483 Exact paid duration

- [x] 32.1 Add tests: dates 800000000.1 and 800028800.3 pay exactly 288002/36000 hours; a span of 1e-5 seconds succeeds with zero hours; a span of 5e-5 seconds likewise. Red: `invalidValue("decimal")` and noisy digits.
- [x] 32.2 Add `ShiftTiming.paidMilliseconds` and build the exact seconds from it in `WorkPayState.include`. Check: focused suites pass.

## 33. F807 Work pay test coverage

- [x] 33.1 Add tests: two entries aggregate hours and gross; an overtime value equal to the paid seconds; an EUR rate converted to USD with a user deduction; fractional-second timestamps. Check: all pass after group 32; a red case is a new finding.

## 34. F488 Quantities per pay basis

- [x] 34.1 Add tests for the three messages in the spec: piece pay with zero pieces, hourly pay with 3 pieces, fixed pay with pieces and with overtime, piece pay with fixed periods. Red: piece pay with zero pieces gives zero gross.
- [x] 34.2 Validate quantities per basis in `WorkPayState.include`. Check: focused suites pass.
- [x] 34.3 Document the quantity rules in `docs/remaining-financial-calculations.md`.

## 35. F810 Business test coverage

- [x] 35.1 Rename the test that claims user tax but passes none. Add cases for `BusinessTaxBase.income`, `.positiveProfit` with a loss, `.manual`, a refund allocation, an asset purchase and a period end after the cutoff (gap `business-future-period`). Check: all pass after groups 13 to 15; a red case is a new finding.

## 36. F809 Habit and warranty test coverage

- [x] 36.1 Add habit cases in `HabitWarrantyTests.swift`: consumed linked and unlinked (gap `habit-unlinked-consumption`), paused dates, future slots and `currentAvoidedStreak` after a consumed slot. Add the warranty parameterized cases of group 30 if not yet present. Check: all pass after groups 20 to 25 and 30.

## 37. F808 Shopping test coverage

- [x] 37.1 Add cases in `ShoppingCalculationTests.swift`: a checked item, an unchecked item, a trashed item and a priceless item with exact `total`, `checkedTotal`, `estimatedItems` and gaps; an EUR item converted to USD; a missing rate gap. Check: all pass after group 28.

## 38. G-life-11 Inventory docs

- [x] 38.1 Add the `BillSettlementCalculation.swift` row (`BillSettlementKind`, `BillSettlement`) to `docs/business-models.md`, update the new fields (`BillSummary.receivedTotal`, `forgivenTotal`, `HabitSummary.upcoming`, `ShiftTiming.paidMilliseconds`) and the renamed validator in the existing rows or text, and name BillSettlement in the shared-bills row of `docs/data-model.md`. TDD is not applicable: documentation. Check: `rg BillSettlement docs` finds both rows and `git diff --check` is clean.

## 39. Closing checks

- [x] 39.1 Run the full `swift test --jobs 3 -Xswiftc -warnings-as-errors` and record the result in evidence.md.
- [x] 39.2 Run `xcrun swift-format format -i` on changed Swift files and `./tools/lint.sh`; record the result.
- [x] 39.3 Run `./tools/openspec.sh validate fix-review-life --strict --no-interactive` and `git diff --check`; record the result.

## 40. Review follow-up

- [x] 40.1 F479: restore the `ContextManifest.validate` revision and lifecycle coverage in `AnalysisRecordsTests/resolvedSnapshotIntegrity` with the module-internal snapshot initializer. Check: the test fails when either manifest guard is removed.
- [x] 40.2 F469: record the cross-source debt and bill settlement claim check as a follow-up in proposal.md.
