# Planning, capital, and life model evidence

Date: 2026-10-03. Scope: pure public Core records and validation. No storage,
calendar execution, forecast service, pricing connection, UI, or financial
execution is implemented by these records. Durable records and their input
values are immutable, Hashable and Sendable. They are not Codable; a future
adapter must map and revalidate its DTOs.

## Owned inventory

| Area | Durable records |
| --- | --- |
| Planning | RecurrenceRule, RecurrenceTerms, Occurrence; Obligation, PaidCoverage; Subscription, SubscriptionTerms, ServiceInterval; Budget, BudgetPeriod, BudgetRule; FundingTarget, FundingAllocation, FundingUse; SavingsGoal; PlannedSpending, PlanVariant, CostComponent, EstimateRevision, PaymentStage, Milestone, PlanActualLink, DepositExposure, Scenario |
| Capital | Debt, DebtTerms, DebtSettlement, CardStatement, InstallmentAgreement; Asset, AssetPosition, AssetMovement, Trade, CostLot, LotDisposal, CorporateAction; PriceObservation, ValuationInput; DepositAgreement, DepositTerms |
| Life | Context, ContextLink, Place; Job, PayTerms, Shift, WorkEstimate; BusinessAllocation, ManualTaxRule; SplitBill, BillParticipant, BillShare; ShoppingList, ShoppingItem; HabitRule, HabitOccurrence; OwnedItem, WarrantyTerms; CalculationSnapshot |

The 59 durable records use shared EntityID, ScopedReference, RecordMetadata,
Money, ExactDecimal and financial dates. Funding availability carries explicit
space identity. Active and archived records retain effects; trash records do not. Additional typed values describe
terms, schedules, prices, shares, purposes, policies, ranges, results and
unknown inputs. Calculation inputs retain typed entity pointers, revisions and
captured values/rate/price bases for historical explanation without requiring
optional detailed audit history. No caller-defined string ID can resolve a
financial foreign reference.

## Observed TDD cycles

The command prefix for each cycle was:
`swift test --scratch-path .local-output/planning-swift --filter <suite>`.
Initial implementations already handled the valid behavior; the next invariant
was added only after its assertion failed. Compiler errors were corrected before
these observations and are not counted as red evidence.

| Suite / test | Observed red | Minimal change and observed green |
| --- | --- | --- |
| ObligationTests / overcoverageIsRejected | Expected throw for due900/coverage901; returned negative remainder -1. The valid900/300 test passed. Red output retained in `.local-output/planning-obligation-red.log`. | Guard remaining amount against negative coverage; same suite passed2 tests. |
| AssetModelTests / ownershipOutsideUnitIntervalIsRejected | Expected throw for ownership1.1; accepted PositionBasis. Unknown-cost positive test passed. | Validate ownership in [0,1]; same suite passed2 tests. |
| WorkModelTests / breakLongerThanShiftIsRejected | Expected throw for3601-second break in3600-second shift; accepted ShiftTiming. Valid break test passed. | Cap break at shift duration; same suite passed2 tests. |
| SplitBillTests / excessiveSharesAreRejected | Expected throw for60+41 against100; returned101. Valid60+40 passed. | Require exact reconciled total; same suite passed2 tests. |
| FundingTests / protectedReleaseRequiresConfirmation | Expected throw for unconfirmed release from protected300; returned200. Other3 funding tests passed. | Check protected-release confirmation before subtracting; same suite passed4 tests. |
| FundingTests / fundingPoolCannotCombineAssignmentsAcrossSpaces | Expected throw for two spaces with10 assigned each against a100 pool; returned80. | Bind FundingAvailability to explicit SpaceID and check all assignment scopes; focused test passed. |
| PlanningLifecycleTests and CapitalLifecycleTests | Four tests recorded5 issues: trash still deducted coverage/assignments/uses/lot quantities and caused plan share over-allocation. Active/archive branches passed. | Validate full-list identities/scopes, then sum only hasFinancialEffect records; same4 tests passed. Bill/context partitions use selected effect records and still require exact reconciliation. |
| CoverageConversionTests / sameCurrencyCoverageCannotInventObligationValue | Expected throw for obligation300 against actual299 in EUR; accepted CoverageAmounts. | Require same-currency equality and compatible rate basis; same suite passed1 test. Added valid/missing/inconsistent cross-currency regression. |
| FundingTests / protectedReassignmentRequiresConfirmation | Expected throw for unconfirmed reassignment from protected300; returned200. Confirmed reassignment already returned200. Red output retained in `.local-output/planning-final-review-red.log`. | Add explicit reassignment confirmation and validate it together with protected release; same two-suite review run passed10 tests. |
| CostHierarchyTests / indirectCostCycleIsRejected and costParentCannotCrossPlanVariants | Both expected throws failed: a two-node cycle and a parent in another PlanVariant passed the initial complete-reference validator. Valid hierarchy, missing parent, duplicate ID and resolved foreign parent checks passed. Same red log records both assertions. | Walk resolved ancestors with a visited-ID set, require matching scope and PlanVariant at each edge; same two-suite review run passed10 tests. |

## Scenario coverage and final focused validation

Observed command:

```sh
swift test --scratch-path .local-output/planning-swift -Xswiftc -warnings-as-errors --filter 'ObligationTests|FundingTests|PlanningBoundaryTests|CostHierarchyTests|CoverageConversionTests|CapitalBoundaryTests|AssetModelTests|LifeBoundaryTests|WorkModelTests|SplitBillTests|PlanningLifecycleTests|CapitalLifecycleTests'
```

Result: **40 tests in 12 suites passed**. This run covered due900/paid300=600,
shared goal/plan funding identity and500/assigned300=200, negative cash deficits,
duplicate coverage/assignment identities, funding overuse, protected release and reassignment,
actual coverage limits, cross-currency accepted conversion basis, month-end and
zone policies, invalid schedules, missing/inverted estimates, plan and cost cycles, cost variant boundaries,
cross-space references, deposit exposure, installment sums, unknown cost/quote,
lot overdisposal, ownership, invalid quantity/rate/date, separate principal and
noncash settlement, split bills, shift breaks, context apportionment, shopping
quantities/discounts, locations, avoided-cost meaning, warranty dates and immutable
snapshot input/result/coverage.

Owned files were formatted with the bundled `xcrun swift-format format --in-place`.
Scoped SwiftLint uses `SCRIPT_INPUT_FILE_COUNT`, absolute `SCRIPT_INPUT_FILE_n`
values and `swiftlint lint --strict --quiet --use-script-input-files`: all36 owned
Swift files passed. Parent runs
the full repository and unsigned analysis gates. Host model tests do not prove
persistence, Simulator financial behavior, E2EE, live integration, or publication.
