# Design

## Context

See proposal.md for motivation. The issue file has 38 findings: 31 confirmed and 7 uncertain (F469, F468, F487, F723, F464, G-life-6, G-life-7). Pure Core code only: no store, network, UI or concurrency change. All types stay immutable and `Sendable`. Pre-release policy applies: no migration, legacy decoder or compatibility shim; every call site changes in the same commit. Where the docs do not settle a product rule, the conservative option is chosen: fail closed or report a gap, and never invent money.

Public test boundaries:

- `LifeCalculationEngine.bill`, `.validateBillPortfolio`, `.business`, `.tax`, `.habit`, `.shopping`, `.warranty` and `.work` in `Tests/VeyrandiCoreTests/FinancialCalculations/`.
- Record initializers and aggregate validators (`SplitBill.reconciledShares`, `ContextLink.validateFullyApportioned`, `ManualTaxRule`, `ShoppingPricing`, `ShiftTiming`, `CalculationQuery`, `CalculationDefinition`, `CalculationResult`) in `Tests/VeyrandiCoreTests/Life/`.
- `ShiftTiming.paidMilliseconds` is public. No test needs `@testable`.

## Goals / Non-Goals

- Goal: one rule per behavior in the bill and business engines, which share the actual-claim code, with exact error values in tests.
- Non-goal: a gap channel for validation errors. Inconsistent input still throws; only the cases named below become gaps.
- Non-goal: cross-source claim checks between bill settlements and `DebtSettlement` records. The debt portfolio engine owns its own claims (G-life-2 and F469 add the bill side only).

## Decisions

### Order of work

Groups 6 (linked repayment helper), 7 (conversion error) and 8 (quantized cap) rewrite the same claim code in both engines. Do groups 5, 6, 7 and 8 in that order. Groups 9 and 10 change the public `BillSummary` shape and group 11 changes the dispute rule, so write the group 3 tests for the dispute guard against the group 11 rule. Group 23 changes `HabitSummary` and group 32 changes `ShiftTiming`; their red state may be a compile failure, which the evidence records. Group 33 adds tests only and runs after group 32.

### Future bill actual (F490)

`validate` resolves the actual with `includeFuture: true`, as `claimActual` and the business engine already do. All other checks (purpose, sign, total) still run on the resolved component. `bill()` then returns a result with `value: nil` and the gap `bill-future-actual` when `actual.event.dates.financialDate > cutoff`, using the captured context, like the existing `bill-rate` gap. Alternative: keep the throw and document it. Rejected: other life engines disclose a future date as a gap, and a bill entered before its expense date is valid input.

### Portfolio coverage (G-life-2, F469)

A single `BillCalculationRead` holds one bill, so no per-bill check can see a second bill. Decision: `LifeCalculationEngine.validateBillPortfolio(_ reads: [BillCalculationRead], currentReadBasis:)`. It requires unique bill ids, builds one `BillCalculationState` per read with its settlements included, then sums two maps across reads: effective share amounts per receivable Debt reference against the Debt principal, and the exact native claim per repayment component (`actualCaps`) against the component limit, after the same quantization as group 8. The error values are the per-bill ones, `outOfRange("bill receivable coverage")` and `outOfRange("bill actual coverage")`. The caller that holds several bills calls it before it accepts a share or settlement. Conservative choice: one Debt MAY back shares in several bills, and the sum is capped, because no doc forbids it and a hard ban would reject a real split of one loan. F469 is uncertain. Its test comes first: two bills each claim 60 of a 100 component and pass alone. The test reproduces, so the validator above is the fix. Claims by `DebtSettlement` against the same component stay with the debt portfolio engine.

### Removed shares (F470)

`validate` passes `read.shares` (not only effective shares) to `reconciledShares`, which already checks space and bill identity for every share and filters effective shares for uniqueness and the sum. An effective settlement that names a removed share keeps throwing `invalidValue("bill settlement share")`. Conservative choice: a settlement must not stay active after its share is removed, so the user trashes both. The throw is now tested and written in `docs/remaining-financial-calculations.md`.

### Linked principal repayment actuals (G-life-1)

`DebtCalculationValidation.actualLimit(component:movements:input:)` only reads the debt direction and the linked liability account from `input`. It becomes `actualLimit(component:movements:direction:linkedAccount:)` with `linkedAccount: AccountUnitReference?`. Two Capital callers change mechanically. The all-same-sign branch and the balanced linked-side branch are unchanged. With `linkedAccount == nil` the balanced branch (debtPrincipal component, one currency, net zero, at least one movement of each sign) returns the sum of movements that have the repayment sign. Bills pass `direction: .receivable` and the account of the share's receivable Debt. Business reimbursement passes `.receivable` and nil, because a business allocation names no Debt. `depositReturn` reimbursements keep the all-positive rule. Alternative: a second Life-only helper. Rejected: two copies of the balanced-movement rule would drift. The bill claim cap then uses the returned limit and not the whole component amount.

### Missing conversion basis (G-life-4)

When `accepted.converted(...)` returns nil in `claimActual` and in the business `include`, the error is `missingReference("accepted conversion basis")`. `currencyMismatch` stays for real currency mismatches. Validation of rate dates at event acceptance belongs to the ledger area. `ReportRowSelection` has the same mapping and belongs to the reporting area.

### Native claim quantization (F482)

The aggregate native claim is `ExactRational`. Before it is compared with the component amount it is quantized to the component currency's minor units with half-even rounding (`QuantizedDecimal` with the ledger conversion policy, the one `PlanningValidation.conversion` uses). The stored running total stays exact, so a later claim adds to the exact value and the quantized aggregate is what the cap sees. Alternative: quantize each claim. Rejected: two claims that each round up would fail although their exact sum fits. The test uses EUR 32.07 at 1.25 with claim 40.09 (exact native 32.072) and 40.10 (32.08).

### Bill summary order and totals (F477, F468)

Rows are built from shares sorted by participant id string, then share id string. `BillSummary` gains `receivedTotal` and `forgivenTotal`, the sums of the converted received and forgiven amounts of non-personal rows. The identity is `personalCost + receivable + receivedTotal + forgivenTotal == sum(original)`. F468 is uncertain. The test comes first and pins the identity; it fails to compile before the fields exist. The fix is the two fields. Alternative: one `absorbedCost` value. Rejected: it hides which part was paid.

### Disputes (F481)

The summary validation changes in two steps. First, the dispute total at the cutoff must not exceed the share amount (`outOfRange("bill share dispute")`). A dispute is a claim about the share, so more than the share is inconsistent history. Second, `disputed = min(dispute total, remaining)`, so a later payment or forgiveness supersedes a dispute. Alternative: validate at record time. Rejected: Core has no write path for settlements yet, and the read-time bound is the same rule. The old guard `remaining >= 0` stays (it is the share claim cap, already tested through `claim`).

### Business client and tax (F471, F480, F487, F484)

The client check requires `hasFinancialEffect` and `roles.contains(.client)`. The counterparty record joins the captured `records`, so a role edit makes the result stale. `ManualTaxRule` for `.rate` and `ShoppingPricing.userTaxRate` call `PlanningValidation.fraction`. A rate of exactly 1 is valid. Alternative: a documented maximum other than 1. Rejected: no tax in the product exceeds 100 percent, and `fraction` is the existing rule for rate fields.

F487 is uncertain. The test comes first: income 100, expense 20, refund 50. Expenses are -30 and the positive-profit base is 130, so it reproduces. Cash-basis netting stays (a refund reduces expenses), but the result adds `business-net-negative-expense`, and the tax profit base uses `income - max(expenses, 0)`, floored at zero. Conservative choice: a refund of an out-of-period expense never raises a tax estimate. Alternative: reject the refund. Rejected: the refund is real cash.

F484: before the tax loop, every choice is captured with `FinancialInputCapture.record` for its rule. A trashed rule is skipped. A rule that does not contain `period.end` adds `business-tax-rule-not-effective` and contributes zero tax. `tax()` itself still throws for direct callers, who pick one rule on purpose. Zero plus a gap is the current signal for an unknown amount (same as habit), and coverage is not complete.

### Snapshots and contexts (F492, F479, F491, F841)

`CalculationQuery` sorts selection by `(spaceID string, calculationOrder)`. `CalculationDefinition` validates each vintage with `PlanningValidation.name`, then stores `Array(Set(...)).sorted()`. `CalculationResult` requires the coverage reason of an unavailable value to be a name and equal to the value reason. `CalculationEvaluation.makeSnapshot` (Calculation area, one line) requires `metadata.state.isActive` and `metadata.revision == .initial`, else `invalidState("snapshot metadata")`. The projection already passes equal reasons.

`validateApportionedTotal` is renamed `validateFullyApportioned` and also requires unique `(context.id)` among effective links of the target (links share one target by the existing check). The empty set stays valid for available zero, because nothing is apportioned. Conservative choice for F841: two named rules. The cap (`total <= available`) is the stored-state rule used by `ContextReportAllocation`, and equality is the rule for a view that claims a full total. Both are written in `docs/domain-model.md`. There is no command path in Core yet, so no call site changes. Alternative: remove the equality validator. Rejected: the domain doc says shares must reconcile when a view claims apportioned totals.

### Habits (F463, F723, G-life-9, F461, F462, F485, F464)

`validateOccurrences` keeps the space check for all occurrences. For occurrences without effect it stops there. For effective occurrences it skips those whose slot is outside `history.period` (F723, uncertain; the test comes first and reproduces: an effective occurrence after the period end makes `habit()` throw). Inside the period, a slot that is not in the nominal set (paused or off schedule) still throws `missingReference("habit nominal slot")`, because it is a recorded fact that the schedule no longer explains and the calculation must not drop it silently. The rule-id check applies to every effective occurrence.

G-life-9: the consumed actual must also have an effective expense or fee component. `ReportFlow.kind(component:movements:)` supplies the expense classification (`expense` true for expense, fee and retainedDeposit). Date windows are not added. The error stays `invalidValue("habit actual coverage")`.

F461: `include` for a slot after the cutoff increments `upcoming` and returns. `HabitSummary.upcoming` is new. No gap is added because a future slot is not missing data; `habit-future-slot` is removed. F462: missing estimate keeps `habit-unknown-estimate`; a failed conversion adds `habit-rate:<code>` and the avoided slot still counts as avoided. The total stays an exact quantity with a non-complete coverage as the signal.

F485: build `[FinancialDate: HabitOccurrence]` for effective occurrences and `[EntityID<LedgerEvent>: LedgerEvent]` for effective events once. This is behavior-preserving, so TDD does not apply as red-green. A characterization test with 5000 slots and 5000 consumed links runs before and after; evidence records the two timings.

F464 is uncertain. The docs say "dated rule versions". The code captures the rule revision in the result context, and an occurrence can state its own estimate. The test comes first: an avoided occurrence with a stated estimate keeps it after a baseline edit, and the captured rule revision changes. It is expected to pass. No code changes. The doc is clarified: a rule version is a record revision, a recalculation uses the current rule, and a user freezes a past estimate by recording it on the occurrence. Alternative: effective-dated baseline terms. Rejected as a new record type without a product need.

### Shopping and warranty (F475, F493)

The shopping guard becomes: every list-linked id is supplied; every supplied item that the list does not link must lack financial effect (then it is ignored after the space check); the count limit is `outOfRange("shopping items")`. Estimated items and gaps are sorted by item id (F477 covers item order). Warranty: `daysRemaining` is nil when expired, 0 on the expiry day.

### Work pay (F483, F488, G-life-7)

`ShiftTiming.paidMilliseconds: Int64` rounds `paidSeconds * 1000` half-even and throws `outOfRange("shift timing")` if it does not fit. `WorkPayState` builds seconds with `ExactDecimal(mantissa/scale 3)` from it. `paidSeconds` stays for display. Alternative: quantize `paidSeconds` to a decimal string. Rejected: that keeps `String(Double)`. Alternative: store whole milliseconds on the record. Rejected: the record shape stays; `Date` is the stored form.

F488: validation moves into `WorkPayState.include` after the term is known, per basis, with the three error values in the spec. Overtime on non-hourly bases is rejected too, because it is silently ignored today.

G-life-7 is uncertain. The test comes first: two overlapping shifts are both paid in full, so it reproduces. Conservative choice: reject. A duplicate import would otherwise double gross, net and hours, which invents pay. The check runs over effective entries of the read, before the cutoff filter, sorted by start, with half-open intervals; zero-length shifts never overlap. Alternative: a gap. Rejected: a gap still returns an inflated number. The capture layer may later dedupe, but Core must not trust it.

### Unconsumed links and docs (G-life-6, G-life-11)

G-life-6 is uncertain and no calculation consumes these links, so there is nothing to reproduce. The test pins the existing same-space rejection for the four record types. The fix is documentation only, and the spec records the boundary.

G-life-11 adds the missing inventory row for `BillSettlementCalculation.swift` (`BillSettlementKind`, `BillSettlement`), names BillSettlement in the shared-bills row of `docs/data-model.md` and in the capital-life-models spec through the ADDED requirement. Other docs: `docs/remaining-financial-calculations.md` (rules for bills, business, habits, shopping, work pay), `docs/domain-model.md` (contexts, baseline versions, snapshot metadata), `docs/business-models.md` (new fields and renamed validator).

### Test-only groups (F818, F845, F807, F810, F809, F808)

These add tests to existing and new files. They assert exact `DomainValidationError` values and exact money. A red test in these groups that is not caused by a planned fix is a new finding: stop and report it.

### Cross-area edits

- `Domain/Capital/DebtCalculationValidation.swift` and `DebtPortfolioEngine.swift`: `actualLimit` parameters (G-life-1). Mechanical, same results for debt callers.
- `Domain/Calculation/CalculationEvaluation.swift`: `makeSnapshot` metadata check (F479).
