# Tasks

Groups follow the issue order of the review file. Each behavior group has a failing-test task, then a fix task; record the real red and green results in evidence.md. All commands run in the `fix-planning-budget-card` worktree. Budget tests live in `Tests/VeyrandiCoreTests/Planning/Budget/`, card tests in `Tests/VeyrandiCoreTests/FinancialCalculations/`, cost tests in `Tests/VeyrandiCoreTests/Planning/`. Budget gap tests match by prefix because group 15 appends the period id.

Implementation order differs from the numbering in three places, to keep each fix covered by its own test first: land groups 12, 13, 14, 15, 16, 17 and 18 (spending and gap changes) before group 11 (F352), which rewrites the spending loop around an index; land groups 26, 28 and 29 before group 27 (F341), which indexes card validation; land group 33 before group 34 (G-9), which rewrites the hierarchy walk.

## 1. F325 Cash funding allocation period

- [x] 1.1 Add tests in `BudgetCashFundingTests`: an allocation inside the period counts; a disjoint allocation adds nothing and raises no gap; an overlapping allocation and a period-less allocation for a non-cutoff period raise "budget funding period" and give no capacity. Red.
- [x] 1.2 Attribute allocations by containment in `BudgetCashFunding.cashFunding` and raise the gap (design: Cash-assignment funding). Check: focused `BudgetCashFundingTests` and the existing cash test pass.

## 2. F324 Cash ratio and card purchase

- [x] 2.1 Add a test: allocation 100, card purchase 40 reassigned to a debt-repayment target and counted as spending; expect capacity 100, remaining 60 and ratio 40 over 100. Add a case where the reassignment goes to an envelope target and capacity is 60. Red for the first case.
- [x] 2.2 Add back reassignments to a `debtRepayment` target in the assigned amount. Check: focused tests pass.

## 3. F326 Cash funding gaps

- [x] 3.1 Add tests: a missing balance of an unrelated account unit keeps capacity known; a missing balance of the allocation source unit gives no capacity; a conversion gap of an unrelated currency keeps capacity known; a missing outstanding entry gives "budget funding outstanding" (use a funding run copy without the entry if the fixture allows, otherwise cover it by review). Red for the first and third cases. (the missing-outstanding case cannot be built: `FundingRun` has no public initializer; covered by review)
- [x] 3.2 Replace the `isComplete` gate with the relevant-gap filter and add the outstanding gap text. Check: focused tests pass. (the missing-outstanding case cannot be built: `FundingRun` has no public initializer; covered by review)

## 4. G-planning-budget-card-3 Budget input capture

- [x] 4.1 Add tests in `BudgetSpendingTests`: two evaluations with different tag links, different closed bases, different date basis and different descendant flag have different `context.inputs`. Red. (tags and contexts are captured from the current per-split maps; F351 changes them to links)
- [x] 4.2 Capture the values on the budget and period records and capture context links as records (design: Calculation capture). Check: focused tests pass and the existing budget tests keep passing. (tags and contexts are captured from the current per-split maps; F351 changes them to links)

## 5. F803 Budget rule coverage

- [x] 5.1 Add tests in `BudgetRolloverTests` and `BudgetSpendingTests`: positive carry below and above the cap in signed and positive-only modes, including a three-period chain; foreign-currency spending with a rate and without one (gap, spending excludes it); an expense that is an interest component counts and a received interest does not; mixed interest direction throws; threshold equality returns true and a negative threshold throws; account, tag and context selectors. Tests that already pass are expected; record any that fail and fix the cause under the matching group. (all pass on current code; mixed interest direction is rejected earlier by `LedgerEvent`, so the budget branch is unreachable and the test pins that boundary)

## 6. F327 Mode inputs and cash carry

- [x] 6.1 Add tests: cash mode with a limit, cash mode with signed rollover and expense mode with cash funding each throw an invalid value; a valid cash period reports carry zero. Red.
- [x] 6.2 Add the mode checks to `BudgetEngine.validate`, set cash carry to zero, and change the existing cash test to rollover none. Check: focused tests pass.
- [x] 6.3 Review follow-up: check the cash mode inputs only on periods with financial effect. Add `BudgetLifecycleTests` cases: a trashed cash period with a limit and rollover next to an active cash period passes (red before the fix); an active cash period with a limit still throws. Check: focused tests pass.

## 7. F332 Carry from unfinished periods

- [x] 7.1 Add tests: carry from a period that ends after the cutoff gives the next period capacity with the carry and a "budget carry provisional" gap, and passes the state to a third period; carry from an ended period and rollover none give no gap. Red. (the test checks the gap text with the period id: exactly the second and third periods carry it, the first has none)
- [x] 7.2 Track `carryProvisional` in `BudgetCalculationState` (design: Rollover from unfinished periods). Check: focused tests pass. (the test checks the gap text with the period id: exactly the second and third periods carry it, the first has none)

## 8. F331 Threshold against exhausted capacity

- [x] 8.1 Add tests: limit 100, signed carry -150, spending 30 gives nil ratio, `capacityExhausted` true and `reaches(1)` true; limit 0 with spending 30 gives `reaches` nil; spending 0 with exhausted capacity gives nil. Red for the first case.
- [x] 8.2 Add `capacityExhausted` and use it in `reaches`. Check: focused tests pass.

## 9. F333 Period expansion at calendar limits

- [x] 9.1 Add tests in `BudgetPeriodBoundaryTests`: monthly periods for December 9999; a 9000-year cycle from 2026; an anchor at 0001-01-01; `.years(Int.max)` still throws. Red for the first two.
- [x] 9.2 Clamp the final end to 9999-12-31 and stop the loop. Check: focused tests and the existing period tests pass.

## 10. F319 Trashed budget periods

- [x] 10.1 Add tests: a trashed period that overlaps an active period does not fail evaluation and has no result row; two active overlapping periods still throw. Red for the first.
- [x] 10.2 Run the overlap check over periods with financial effect only. Check: focused tests pass.

## 11. F352 Budget spending index

- [x] 11.1 Add a characterization test with 366 daily periods and 2000 events that compares per-period spending with an expected table. It passes before and after; red is not expected for a performance change.
- [x] 11.2 Build the spending index once per evaluation (design: Budget performance). Check: all budget tests pass unchanged.

## 12. F320 Missing-date gap

- [x] 12.1 Add tests: an income event without the bank date keeps spending known and raises no gap; an expense without the bank date raises the gap in every period. Red for the first.
- [x] 12.2 Raise the gap only for events with a consumption component. Check: focused tests pass.

## 13. F351 Tag and context links

- [x] 13.1 Add tests: a tag link on an unsplit component, on an event and on a split matches a tag rule; a context link on an event matches a context rule; a trashed context link does not; an apportioned context link raises "budget context share"; a link to a missing target throws a missing reference. Red.
- [x] 13.2 Replace `tags` and `contexts` with `tagLinks` and `contextLinks`, validate them, and match slices from the links (design: Spending selection). Update the existing tests. Check: focused tests pass.

## 14. F329 Unclassified refund

- [x] 14.1 Add a test: expense 100 in Food and an unclassified refund 20 with an include rule for Food gives spending 100 and an "unclassified refund" gap; a budget without category rules gives spending 80 and no gap. Red for the first.
- [x] 14.2 Raise the gap for a non-selected split-less refund when an active inclusion rule is category-restricted. Check: focused tests pass.

## 15. G-planning-budget-card-4 Gap attribution

- [x] 15.1 Add tests: with two periods and an unconverted EUR expense in the first, only the first period lists a gap ending with its id and reports incomplete; a repeated gap appears once; the result list is the union. Red.
- [x] 15.2 Add `gaps` and `isComplete` to `BudgetPeriodCalculation`, collect per-period gaps in `include`, and update the existing "budget rule review" assertion. Check: all budget tests pass.

## 16. F322 Archived budget rules

- [x] 16.1 Add tests: an archived include rule still restricts spending; a trashed exclude rule has no effect. Red for the first.
- [x] 16.2 Filter rules by `hasFinancialEffect`. Check: focused tests pass.

## 17. F321 Rule priority

- [x] 17.1 Add tests: include priority 1 with exclude priority 5 counts the expense and raises no gap; swapped priorities exclude it; equal priorities exclude it and raise "budget rule review"; no match keeps the default inclusion. Red.
- [x] 17.2 Resolve by the lowest priority group (design: Spending selection). Update `docs/remaining-financial-calculations.md`. Check: focused tests and the existing selection tests pass.

## 18. F330 Closed snapshot linkage

- [x] 18.1 Add tests: a snapshot period without a basis lists "budget closed basis missing" and has no closed spending; a basis for a period without a snapshot throws an invalid value. Red.
- [x] 18.2 Check the linkage in `validateAssociations` and `include`, and add a snapshot reference to the existing divergence test. Check: focused tests pass.

## 19. F342 Card capture values

- [x] 19.1 Add a test: two reads with equal ids, revisions and amounts but different use kinds, allocation periods or consumption rates give different `context.inputs`. Red.
- [x] 19.2 Add the named values in `CardFundingCapture` (design: Card capture). Check: focused tests pass.

## 20. G-x-invariants-api-13 Card capture cost

- [x] 20.1 Add a characterization test with 3000 events that checks the captured input count and one sample record. It passes before and after; red is not expected.
- [x] 20.2 Collect all event records and call `capturing` once. Check: card tests pass unchanged.

## 21. F334 Repeated card request

- [x] 21.1 Add tests: a request resubmitted against a stale read fails with a conflict; an identical request on a fresh read is accepted while capacity remains and rejected when it would exceed the actual or allocation. These pass today; the decision is no code change (design: Card summary).
- [x] 21.2 Add one sentence to `docs/remaining-financial-calculations.md`: repeated requests are separate partial reserves; the basis check rejects a stale retry.

## 22. F337 Card summary reserve

- [x] 22.1 Add tests: a 40 EUR allocation with an EUR to GBP estimate rate and USD reporting returns the USD reserve; with no EUR to USD rate the summary returns a "card-reserve-rate" gap and nil unreserved debt, and does not throw. Red.
- [x] 22.2 Sum the target outstanding through the read's reporting rates in `CardFundingEngine.summary`. Check: focused tests and the existing summary tests pass.

## 23. F354 Zero card debt

- [x] 23.1 Add a test: a card with balance 0 EUR and no rate gives unreserved debt zero in the reporting currency and no "card-debt-rate" gap. Red.
- [x] 23.2 Short-circuit a zero debt. Check: focused tests pass.

## 24. G-planning-budget-card-8 Shortage field and gap codes

- [x] 24.1 Add tests for the gap vocabulary ("card-balance", "funding-balance <id>", "funding-conversion SRC/DST", sorted) and for `readFundingShortage` on a fully funded card while other allocations exceed cash. Red.
- [x] 24.2 Rename the field, map gaps to stable codes, and document the field. Check: focused tests pass.

## 25. F340 Purchase source

- [x] 25.1 Add tests: a purchase whose source allocation targets another card's reserve throws; an envelope source still works; an existing purchase link with a reserve source gives a conflict. Red for the first and third.
- [x] 25.2 Reject `debtRepayment` sources in `make` and `existingUse`. Check: focused tests pass.

## 26. F318 Trashed bindings and links

- [x] 26.1 Add tests: a trashed binding does not fail accept or summary for another card; a card can be rebound after its binding is trashed; a trashed link neither counts nor fails. Red.
- [x] 26.2 Filter bindings and links by financial effect in `CardFundingValidation.validate`. Check: focused tests pass.

## 27. F341 Card validation index

- [x] 27.1 Add a characterization test with 2000 links over 2000 events that accepts and summarizes within the normal test run. It passes before and after; red is not expected.
- [x] 27.2 Index events, uses and links by id once in `validate`. Check: all card tests pass unchanged.

## 28. F353 Links after the cutoff

- [x] 28.1 Add tests: a read with an existing link whose actual is dated after the cutoff summarizes successfully; a new request for that actual fails. Red for the first.
- [x] 28.2 Add the cutoff flag to `actual` and skip the check for existing links. Check: focused tests pass.

## 29. F339 Joint purchase cap

- [x] 29.1 Add tests: a card purchase of 40 with a consumed funding use of 30 rejects a reserve request of 20 and accepts 10; a repayment keeps its existing shared cap. Red for the first.
- [x] 29.2 Add the consumed native amount to the purchase coverage total, computed once per validation. Check: focused tests pass.

## 30. F336 Payment credited part

- [x] 30.1 Add tests: an event paying card 1 and card 2 with equal same-currency amounts rejects the card 1 payment with the card 2 binding; a valid same-currency payment still passes; an event with two foreign payments rejects acceptance; the existing single foreign payment passes. Red for the first and third.
- [x] 30.2 Restrict the same-currency credit to the actual component and require one outgoing principal component for foreign payments. Check: focused tests pass.

## 31. F343 Cost pricing consistency

- [x] 31.1 Add tests in `CostPricingTests`: quantity without a unit price throws; a unit price with a non-empty estimate throws; a unit price alone has quantity one; quantity 3 and price 10 give low, target and high 30. Red for the first two.
- [x] 31.2 Validate in `CostPricing.init` and update `RemainingPlanFixture` to pass a quantity only with a price. Check: focused tests and the plan tests pass.

## 32. F344 Optional cost totals

- [x] 32.1 Add a test: an optional component without a price keeps the totals unknown and raises "unknown plan cost". It passes today; the decision is no code change. (not reproduced: the test passes on current code)
- [x] 32.2 State in `docs/remaining-financial-calculations.md` that `required` affects completion only and optional costs stay in totals.

## 33. F346 Cost hierarchy lifecycle

- [x] 33.1 Add tests in `CostHierarchyTests`: a trashed component with a missing parent passes; an effective component with a missing parent throws; a cycle through a trashed component is still found from an effective root. Red for the first.
- [x] 33.2 Start chains only from components with financial effect. Check: focused tests pass.

## 34. G-planning-budget-card-9 Cost hierarchy cost

- [x] 34.1 Add a test with a 10000-component chain, a 10000-component star and a cycle at the end of a long chain; results equal the old errors. Passes before and after; red is not expected.
- [x] 34.2 Replace the per-component walk with one memoized pass (design: Plan costs). Check: all hierarchy tests pass unchanged.

## 35. F345 Estimate revisions and expiry

- [x] 35.1 Test not applicable: no behavior changes. State in `docs/remaining-financial-calculations.md` that `PlanCostEngine` does not read estimate revisions or quote expiry and that stale marking is a later slice.

## 36. F347 Card and budget edge tests

- [x] 36.1 Confirm that these tests exist from other groups, and add any missing: trashed card bindings and links (26.1), trashed budget periods (10.1), duplicate identical card request (21.1), summary with an unconvertible allocation (22.1).

## 37. F359 Lifecycle, FX, rollover and boundary tests

- [x] 37.1 Confirm that these tests exist from other groups, and add any missing: archived and trashed budget rules (16.1), capped and positive-only rollover chains (5.1), foreign-currency gaps (5.1), year 1 and year 9999 boundaries (9.1), allocation period mismatch (1.1).

## 38. Integration

- [x] 38.1 Run the full `swift test --jobs 3 -Xswiftc -warnings-as-errors` and fix failures caused by this change.
- [x] 38.2 Format changed Swift files with `xcrun swift-format format -i` and run `./tools/lint.sh`.
- [x] 38.3 Run `./tools/openspec.sh validate fix-review-planning-budget-card --strict --no-interactive` and record the commands, red and green results in evidence.md.

## 39. Review follow-up

- [x] 39.1 Review F341: `manyLinksAreAcceptedAndSummarizedInOneRun` still takes about 14.6 s in a debug build because of `FundingBackingState.resolveAllocations` in the funding engine. That is another area. The follow-up is recorded as a separate task for the funding-engine area, and the 2000-link count stays unchanged.
- [x] 39.2 Review: reword the unpushed commit subjects that exceed 72 characters and give the format commit a body.
