# Planning calculation contracts

These are pure Core projections. Each result carries the current read basis, cutoff,
reporting currency, dated rates, formula revision, captured record revisions and gaps.
A changed read or a conflicting captured revision rejects reuse. These engines do not
post ledger events, reserve cash, mark obligations paid or change fulfillment.

## Budgets

`BudgetPeriodEngine` derives day, week, month and year cycles from one anchor.
Month and year boundaries clamp the original anchor day in each target month.
Thus January 31 becomes February 29 and then March 31 in a leap year. A direct
seek locates distant periods without generating all prior periods. Results include
whole periods that intersect the requested interval. The caller controls the output
limit (default 10,000, maximum 100,000); dates must remain in the supported date range.

`BudgetEngine` reads accepted ledger components and classification splits. A split
replaces its original component for selection; it does not add a second amount.
Rules combine category, account, tag and context constraints. Category descendants
are included by default and can be disabled. No include rule means default inclusion.
A matching exclusion wins. Equal top priorities with opposite decisions add a review
gap. Expense, fee, retained deposit and outgoing interest count as consumption;
refunds subtract on their selected date. Principal and transfer amounts do not count.
The selected financial, local-event, bank-booking or bank-value date is mandatory.
A missing date or rate preserves a gap instead of choosing another date or zero.

For an expense-limit period:

- `capacity = limit + preceding carry`.
- `remaining = capacity - spending`.
- None rollover produces zero. Positive-only rollover uses `max(remaining, 0)`.
  Signed rollover preserves the deficit. A cap limits positive carry only.
- `ratio = spending / capacity` requires positive capacity. Threshold comparison is
  exact and accepts a nonnegative threshold.
- A retained closed spending basis stays separate; divergence is current spending
  minus that basis. The engine does not overwrite the historical closed value.

For cash-assignment mode, `BudgetCashFunding` supplies a validated `FundingRun`
and one shared funding target. Capacity is assignment less release or reassignment;
remaining is outstanding assignment after uses. Ledger spending stays separate and
is not subtracted again. Assignments with a period belong to that exact period;
unperioded assignments belong only to the period that contains the cutoff.
An incomplete funding result or missing conversion withholds capacity and remaining.
Rollover is shown as information; it does not create another assignment.

## Plan estimates, actuals and completion

`PlanCostEngine` validates the root and descendant plan tree, cost tree and selected
variants. Exclusive alternatives cannot be selected together. Each selected cost is
counted once. Quantity times unit price produces a known low/target/high amount.
Otherwise, explicit estimate bounds remain independent; a missing target stays unknown.
Tax is a nonnegative rate times explicit selected base components. Tax dependencies
use a topological traversal; missing or cyclic bases fail. The graph is limited to
100,000 dependency edges and plans to 10,000 variants and components.

Additive rows produce cash need. Included child rows do not add cash. Refundable
deposit rows produce exposure instead of consumed cost. An included child with a
different refundable classification reclassifies its share of the parent amount.
The three bound totals must remain ordered and nonnegative. Fees and contingency
remain explicit rows. Reporting conversion uses the captured dated rate selection.
Cancellation preserves the historical estimate and actuals, while intent cash excludes
only the canceled plan's selected costs. Active descendant intentions remain visible.

`PlanActualEngine` validates all supplied actual links globally before selecting one
plan. Their summed shares cannot exceed the accepted source component. Future actuals
participate in allocation-cap validation but do not enter an earlier cutoff result.

- Gross paid sums outgoing allocated expense, fee and deposit payments.
- Confirmed refunds and deposit returns reduce net cash paid.
- Consumed cost includes expense, fee and retained deposits, minus expense refunds.
  Deposit exposure and deposit return are separate from consumption.
- Variance is actual consumed cost minus the selected consumed target estimate.
- Active intent need is `max(intent cash - paid toward active intent, 0)`.
  Unpaid cash is the greater of that need and active commitments, plus surviving
  commitments of canceled plans. Cancellation does not erase an existing obligation.
- Missing conversions or deposit evidence withhold variance and unpaid cash. Known
  native contributions remain identified as partial results with gaps.

`PlanDepositSettlement` links one exposure to a confirmed return or retention share.
The exposure's original paid amount must equal actual allocation to that cost/payment,
including a partial allocation. Settlement shares must match actual links and stay
within source caps. Declared returned and retained totals must match those shares.
As-of exposure subtracts only dated settlements. Future returns do not reduce current
exposure. Multiple payments and one allocated return are counted once. Disputed money
is a subset of refundable exposure and is shown separately; it is never subtracted twice.

`PlanCompletionEngine` requires explicit fulfillment or waiver of each active required
cost, and payment, settlement or waiver of each required stage. Optional stages do not
block fulfillment. Required milestones also need fulfillment or waiver. A canceled
root cannot complete. Canceled descendant intentions do not require fulfillment;
their surviving required payment stages still require settlement. Active associations
cannot reference trashed costs. Trashed roots return an unavailable result.

`PlanComparisonEngine` requires the same read, cutoff, reporting currency, rates,
exchange selection policy, horizon and included cost kinds. It sums only additive included rows and subtracts
right from left for each bound. Unknown bounds stay unknown. Forecast assumptions
and completion states never create an actual transaction.

## Savings goals

`GoalProgress` validates the exact target captured by the supplied funding run.
It sums outstanding assignment to that target once. Goal and plan views can read the
same target without creating a second reservation. For target `T` and funded amount `F`:
`needed = max(T - F, 0)`, `overfunded = max(F - T, 0)` and `ratio = F / T` only if `T > 0`.
A zero target has no ratio. Unknown assignment conversions withhold dependent claims.
Funding backing gaps remain explicit and do not turn reservations into income.

## Subscriptions

`SubscriptionCostEngine` separates dated scheduled cost, accepted actual cost,
normalized monthly cost and service access. Scheduled dates come from the anchored
obligation calendar, effective recurrence terms, effective price terms and overrides.
Paused and skipped slots do not charge. Missing effective price produces an unknown
scheduled bound. Actual links share a globally capped source component and match the
subscription's counterparty. Access and templates never assert payment.

Current normalized price uses these exact factors:

- Monthly: `1 / every`.
- Yearly: `1 / (12 * every)`.
- Daily or day interval: `146097 / (4800 * every)`.
- Weekly: `146097 * selected weekdays / (4800 * 7 * every)`.

The day factor is the Gregorian 400-year mean month. It is an analytical convention,
not a replacement for calendar occurrence dates. Current trial access produces known
zero normalized cost. Scheduled real charges and actual charges remain independent.
Inclusive overlapping access intervals form a union; trial days take precedence over
other access kinds. Access calculation supports at most 36,600 days per interval.

`SubscriptionDiscovery` needs at least three accepted outgoing expenses with one
merchant and currency. It recognizes exact equal positive day intervals or anchored
calendar month/year intervals with month-end clamping. Price can vary: low/high are
observed extrema and target is the exact median (the mean of two middle values for an
even count). Candidates remain uncertain. A retained merchant/currency/cadence pattern
suppresses a dismissed candidate even when its price changes. Discovery stays local
and creates no subscription or ledger posting.
