# Financial calculation runtime

This document lists the pure Core calculation families added by
`complete-financial-calculations`. It describes code contracts, formulas and
resource limits. It does not establish UI, persistence, export, sync or provider
activation. See [the domain model](domain-model.md),
[exact financial arithmetic](numerical-contracts.md),
[numerical analytics](numerical-analytics.md) and
[statistical calculation rules](insights/calculation-rules.md).

## Common read and evidence

`FinancialCalculationContext` retains `CalculationReadBasis`, financial cutoff,
reporting currency, supplied FX observations, optional exchange-selection policy
and scoped `CalculationInputRevision` values. The context is canonical: rates are ordered by
observation ID, inputs by reference and each input's values by field name, so contexts
built from the same data are equal in any caller order. Freshness requires equality of the
whole read: space, principal, store identity, store generation and access revision.
A matching generation alone does not prove freshness or access authority.
`FinancialInputCapture.record` fails with a scope mismatch when the record metadata and the reference belong to different spaces. A trashed record can still be captured. An adapter that derives the reference from the metadata uses the overload that takes the entity ID.

`FinancialCalculationResult<Value>` retains that context, formula name, formula
revision, typed value and sorted unique gaps. A value without gaps is complete;
a value with gaps is partial; a missing value is unavailable. A known subtotal
must not be presented as a complete total. The exact-value snapshot bridge emits
an exact input only from complete coverage. A partial value stays missing at that
boundary. Conflicting input revisions or captured field values fail.

Record-based calculations capture scoped revisions. Results that need additional
request evidence retain typed reads, selections, policies or original scenarios.
For example, report comparison retains both report bases, cash retention retains
its ledger read and window, and a growth comparison retains both paths. Retained
evidence is local data; a pure calculation does not create a saved database record.
`LifeCalculationEngine.tax` returns `ManualTaxCalculation`: `read` retains the
full base, date and rule; `calculation` holds the exact result and coverage.
The captured rule fields retain its method and effective interval. This request
stays available even when a fixed-amount conversion is missing.
`FinancialLedgerRead` captures accounts, currency units, openings, catalog entries,
events, components, movements and splits. Canonical captured fields include
opening `date`/`amount`, event `financialDate`, and component/movement/split `amount`.
Its component resolver excludes future actuals by default. Explicit `includeFuture`
permits cap validation over a full captured allocation history; it does not include
that future money in an earlier as-of result.

Exact money, ratios and quantities use `ExactDecimal`, `ExactRational` and typed
units. Repeating results stay rational until an explicit quantization boundary.
Checked representational overflow fails. Execution limits below are resource
limits, not a product ceiling on money amounts. Requests fail when they exceed a
limit; calculations do not silently truncate inputs.

`ExchangeSelection.select` considers direct and inverse observations on or before
the cutoff. Inversion is exact. The policy can restrict source (the allowed source
filters every observation, a manual override included; a name without `:` matches the part of the
provenance source before its first `:`), maximum age and manual precedence. The order is manual first when preferred, then the latest date, then a
direct quote before an inverted one, then the lower observation ID. Observations
that differ only in orientation never conflict, because a rounded reciprocal is not
a second quote. Unequal observations of the same date, manual status and
orientation fail as a conflict. Missing or stale FX
does not become parity. TWR valuations and investor flows select rates on their
own financial dates under the captured exchange policy. Scenario FX is a retained assumption, not a future quote.

Accepted transaction conversion and reporting FX have different roles. A linked
cash settlement must use its accepted event/request basis for native money caps.
Card repayment evidence must not use a later market rate to change the recorded
payment. Event conversion for native claims and account shares is selected on the
linked actual's financial date. A later reporting cutoff cannot replace it. A
separately reviewed single request conversion retains its stated request basis.
Funding consumption sums the exact translated claims for an actual component,
then applies one common posting quantization policy to that aggregate. Mixed
policies fail. Per-use rounding cannot erase many small claims before the cap.
Posting comparison can include one stated rounding residual; it is not a claim
that the unrounded subtotal equals the posted amount.

Trashed records have no financial effect. Archived records retain their financial
effect. Removed links must not make retained trash an active financial claim.
Negative balances, overpayment credits and refund surplus are distinct outcomes.
Missing origin, missing price or missing denominator is not known zero.

## Public family inventory

| Family | Public calculation boundary | Main retained basis |
| --- | --- | --- |
| Budgets | `BudgetPeriodEngine.periods`, `BudgetEngine.evaluate`, `BudgetEngine.dailySpending` | Periods, rules, ledger, closed bases and cash funding; the spending of each day of one period |
| Plan costs | `PlanCostEngine.evaluate`, `PlanComparisonEngine.compare` | Selected variants, hierarchy, taxes and aligned cost scope |
| Plan actuals | `PlanActualEngine.evaluate`, `PlanCompletionEngine.evaluate` | Actual links, deposit settlements, commitments and fulfilment |
| Goals | `GoalProgress.evaluate` | Goal, target and current funding run |
| Subscriptions | `SubscriptionCostEngine.evaluate`, `SubscriptionDiscovery.evaluate` | Calendar terms, access intervals, actual links and dismissals |
| Cards | `CardFundingEngine.accept`, `CardFundingEngine.summary` | Current funding read, reserve binding and reviewed actual adjustment |
| Debt | `DebtEngine.evaluate`, `DebtEngine.evaluatePortfolio` | Dated terms, settlement portions and linked actuals |
| Debt payoff | `DebtPayoffEngine.evaluate` | Dated budgets, loans, minimums, strategy and fees |
| Installments | `InstallmentEngine.schedule`, `amortization` | Ordered dates, principal allocation and annuity policy |
| Deposits | `DepositEngine.evaluate`, `closeEarly` | Dated flows, terms, capitalization and early-close policy |
| Holdings | `AssetPositionRun.evaluate` | Anchor, movements, ownership and corporate actions |
| Cost basis | `CostBasisEngine.inventory`, `acquisitionCost`, `dispose`, `split`, `evaluate`; `CostBasisInventory.transferred` | Exact lots and, for history, trades and accepted cash selections |
| Valuation | `ValuationEngine.evaluate`, `PortfolioAllocationEngine.evaluate` | Holding read, selected quote, freshness, aligned exchange policy, merged inputs and target weights |
| Economic wealth | `NetWorthEngine.evaluate` | Explicit economic identities and signed positions |
| Returns | `PortfolioReturnEngine.timeWeighted`, `moneyWeighted` | Dated valuations/flows and numerical error policy |
| Growth scenarios | `CapitalGrowthEngine.simulate`, `compare` | Period timing, fees, tax, inflation and original paths |
| Equivalents | `FinancialEquivalentEngine.earning`, `saving` | Selected cost, matched earnings/hours or observed saving pace |
| Price alignment | `PriceAlignmentEngine.cpi`, `ppp` | Series compatibility or purpose-specific PPP factor |
| Distribution | `EmpiricalDistribution.position`, `ThresholdDistribution.position` | Exact weighted observations or approved threshold bands |
| Statistical facts | `StatisticalComparisonEngine.compare`, `PopulationReachEngine.evaluate` | Complete metric contract, approved transformations and population |
| Cash retention | `CashRetentionEngine.evaluate` | Per-unit FIFO history, window, purposes and transfer evidence |
| Reports | `FinancialReportEngine.calculate`, `compare`; `FinancialReport.grouped` | One scoped selection, date role, rows and comparison bases |
| Life tools | `LifeCalculationEngine.work`, `business`, `tax`, `bill`, `shopping`, `habit`, `warranty` | Scoped records, effective terms and typed requests |
| Evidence review | `EvidenceMatchingEngine.candidates` | Stable evidence identities, fingerprints and explicit decisions |

Ledger execution, obligation expansion, projection and funding are the existing
foundations for these families. See [accounting, obligations, forecasts and
funding](financial-engines.md). The calculations above do not bypass their
acceptance and common-read checks.

## Budgets, plans, goals and subscriptions

Budget periods follow their original anchor. Monthly/yearly boundaries clamp an
absent month day without moving the anchor for later periods. When the next
boundary lies after 9999-12-31, the last period ends on 9999-12-31 and no
later period exists; a cycle size that overflows is still rejected. Expense-limit
spending uses one component/split selection and confirmed refunds. The financial
cutoff applies before any selected bank or local date:

`spending = eligible expense - eligible refund`

`capacity = period limit + prior carry`; `remaining = capacity - spending`.

The ratio is `spending / capacity` when capacity is positive and spending is
known. When the stated limit (or the assigned amount in cash mode) is positive
but carry leaves no capacity, the ratio stays unavailable, and a period with
positive spending reports `capacityExhausted`: every threshold counts as
reached. A zero stated limit has no threshold state.

Rollover is zero, positive-only or signed. A cap restricts only positive carry.
An unknown prior carry makes dependent capacity unknown. Carry from a period
that ends after the cutoff is provisional: later periods keep the value and list
a "budget carry provisional from <source period id>" gap, followed by the usual period
attribution, while that carry flows into them. The source is the period whose rollover produced
the carry, so a chain of unfinished periods lists a different text for each receiving period. Closed periods retain
their previous basis and expose divergence after an actual correction. Cash
assignment budgets use current funding assignments and outstanding backing;
they do not convert an expense limit into available cash. An allocation counts
for a budget period when its own period lies inside the budget period, or when
it has no period and the budget period contains the cutoff. An allocation in a
disjoint period belongs to that other period. An allocation that overlaps the
budget period without lying inside it, and a period-less allocation for a
period without the cutoff, cannot be attributed: the budget reports a gap and
its capacity stays unknown. Capacity is the allocation minus released and
reassigned uses. A reassignment to a debt-repayment target is the funding move
of a card purchase, which spending already counts in full, so capacity keeps it
and `capacity - spending = remaining` holds. A manual move into a repayment
reserve is also kept: the budget has no link to the card request that tells
the two apart. A funding gap blocks the budget only when it concerns the
source unit or the currency of an allocation on the target.

A cash assignment budget takes its capacity only from funding: its periods
carry no limit and no rollover, because outstanding backing is already moved
by the user into the next allocation and a carry would count it twice. An
expense-limit budget takes no cash funding. Input that does not fit the mode is
rejected instead of ignored.

Trashed budget periods have no result and do not take part in the overlap
check; two active periods that overlap are rejected. An event without the
selected date raises a "budget missing date" gap only when it has a consumption
component. Budget rules read tag links on the event, the component or the split,
and effective context links on the event, the same records the report engine
reads. A link must point at an existing ledger record. A context link with an
apportioned amount cannot be counted, because the budget has no share rule: a
slice that matches a rule only through such a link raises a "budget context
share" gap and is not counted. A refund component without classification
splits has no category: when it is not selected and an active inclusion rule is
restricted by category, the budget raises a "budget unclassified refund" gap,
because the refund may belong to a counted expense.

A budget rule has an effect unless it is trashed: an archived rule still
includes or excludes spending, like an archived budget, period or event.

Budget rules resolve like classification rules: the matching rules with the
lowest rank decide. If they all include, the slice counts; if any
excludes, it does not. A tie between an include and an exclude rule excludes the
slice and raises a "budget rule review" gap. When no rule matches, the slice
counts unless the budget has an inclusion rule.

A period with a `closedSnapshot` reference is closed, and the retained read
supplies its closed basis. A closed period without a basis raises a "budget
closed basis missing" gap and reports no closed spending. A basis for a period
without a snapshot reference is rejected, because it would show divergence for a
period that was never closed.

Every budget gap belongs to one period: its text ends with " period <id>", and
`BudgetPeriodCalculation.gaps` lists the gaps of that period, each once.
`isComplete` is true when the list is empty. Spending stays the known partial
sum, so a consumer reads `isComplete` to learn whether it is exact. The result
gap list is the union of the period lists.

`BudgetEngine.dailySpending` (formula `budget-daily-v1`) gives the spending of one
period by financial day with the same selection, refund, and conversion rules as
`evaluate`, so the days add up to the period spending and carry the same gaps. A
day without spending is absent, a day after the cutoff is absent, and a period
without financial effect gives no value. The native budget pace chart draws its
cumulative series from it.

`BudgetEvenPace` gives the even pace of one period (owner decision 2026-11-09).
`BudgetEvenPace.charges` selects the planned payments of the period with the
budget rules and the conversion of `evaluate`. A payment without a rate adds a
gap and no charge, and a rule that selects by tag or context adds a gap. A
planned amount is never negative. The spread is the capacity less all planned
charges, never below zero. The even-pace amount at the end of a day is the spread
times the passed days (that day included, 0 before the period, all of it after)
divided by the period days, plus each planned charge due by that day. Status:
spending above the capacity is over; spending equal to the capacity is on pace;
spending above the even-pace amount is ahead by the exact difference; any other
spending is on pace. Every value is exact, and display rounds. A gap leaves the
pace unknown, so the app shows no line, tick or status.

A budget result captures, besides record revisions, the date basis, the
category descendant flag, the tag links, the context links, and per period the
closed basis and the cash funding target as named input values. Two runs that
differ in any of them have different captured inputs.

Plan unit costs use `quantity * unit price`; a unit price without a quantity
means quantity one. A cost is priced either by a unit price or by an estimate
range: a quantity without a unit price, or a unit price together with an
estimate range, is rejected. Low/target/high scenarios retain missing endpoints. Tax components use an explicit component base and user rate.
`required` affects plan completion only: an optional cost stays in the totals, so
an optional cost with an unknown price keeps the totals unknown and raises the
unknown-cost gap. Included children and included taxes do not add cost twice. Exclusive variants
cannot be selected together; hierarchy and tax cycles fail. Cash cost, consumed
cost and refundable deposit exposure remain separate. Cancelled intent can stop
future intent cost while surviving commitments remain payable.
`PlanCostInput.revisions` holds `EstimateRevision` quotes. The effective revision of a
component is the one with financial effect that was observed before the end of the cutoff day
(UTC), with the latest observation; equal observations go to the higher record revision, then
the lower id. It replaces the estimate range of its component. A quote is expired when its
`EstimateBasis.expiresAt` is earlier than the start of the cutoff day in UTC, so a quote that
expires during the cutoff day is still valid. An expired effective revision keeps the values and
adds the gap `expired estimate <component id>` with the cost kind. A revision must belong to the
input space and name a component of the input, and an active revision for a component that has a
unit price fails with `invalidValue("estimate revision unit price")`. Trashed revisions and
revisions observed after the cutoff day change nothing. Each revision is a captured input.
A plan with no selected variant has no value and a gap; a selected variant without
components is a known zero. `required` governs completion only, so a selected optional
component counts in every total. A tax base that is trashed, unselected or dropped
(for example an included child of a trashed parent) makes the tax range unknown with a
gap; a base outside the input components and a tax cycle fail. Components of a plan
without financial effect (a trashed descendant) add nothing, while a cancelled
descendant keeps its cash. A trashed plan returns the inactive plan result before its
selected variants are checked.
An included child never changes the cash total. An included child without a price adds
a gap only when it moves value between a deposit and its non-deposit parent, because
only then do consumed cost and refundable exposure depend on it. A child whose chain of
included-in-parent links reaches a dropped cost is unavailable: it gets the missing
parent gap and is not recorded. Each present bound of an included child must not exceed
the same bound of its parent, otherwise the evaluation fails. A deposit child moves
value by interval subtraction (the lowest consumed cost is the parent low bound minus the
child high bound, raised to zero), and a tax base that lists a parent and its included
descendant counts the descendant once. The base of a tax is the stated amount, so
`included` only keeps the tax out of the totals and does not derive a tax-inclusive
portion.
Descendant plans roll up once; cancellation excludes only the cancelled plan's
intent costs. Active descendants retain their intentions. Required surviving
payment stages still need settlement.

Plan actuals validate eligible linked components and shared actual caps.
`net cash paid = gross paid - confirmed refunds`; expense refunds reduce consumed
cost, while returned deposits reduce cash exposure. Retained deposits become
consumed cost through a separate settlement. Variance compares known consumed
cost with the selected target. Unpaid cash includes surviving commitments.
A `PlanCommitment` is an `Obligation` record with its calendar item (same
obligation); the plan of a commitment is the plan named by the obligation owner.
Any other owner, or a plan outside the estimate, is a missing reference, and the
obligation record is a captured read input. A commitment whose obligation has no
financial effect adds nothing, and such an obligation does not settle a stage. An active link to a trashed cost is
invalid. An active link to a cost outside the selected estimate adds a gap that
names the link. A trashed plan returns no value with the estimate gaps.
A deposit exposure, and the exposure, return and retained deposit links, belong to
active deposit costs. For a cost with an exposure, returns and retentions are valued
from the accepted native settlements converted once to the reporting currency, so
`refunded` and `consumed` do not depend on market rates. A return or retained link on
a cost without an active exposure adds a gap. A refund above the payments of its cost
adds a gap and hides variance and unpaid cash. `payableCommitments` is the total of
payable commitments and `survivingCommitments` is the subtotal of cancelled plans.
Completion counts only active required costs of selected variants (`selectedVariants`)
that have financial effect, owned by an active plan that is not cancelled; the same
costs decide which required stages must be settled. A milestone without financial
effect never blocks. The stage obligation records are captured read inputs, and the
result lists the optional stages and the required milestones.
Payment does not establish fulfilment: completion requires required components,
stages and milestones, with explicit waiver/optional decisions. A cancelled plan
cannot complete. Plan comparison takes one basis (a horizon and a non-empty set of
included cost kinds). Both calculations must carry that horizon (`PlanCostInput.horizon`),
so a different or absent horizon is rejected, and they need a common calculation
context, including the exchange policy. Gaps of excluded cost kinds do not reach the
comparison. Its conservative
difference range is `[left.low - right.high, left.target - right.target,
left.high - right.low]`; paired endpoint differences are not interval bounds.
`PlanDepositSettlement` states a return or retention share against one exposure
and actual allocation. Partial and multiple payments must conserve their accepted
allocation; future returns do not reduce current exposure. Disputed amounts remain
a subset of refundable exposure, without a second subtraction. Native foreign
settlement uses the linked actual event conversion, including an exact inverse.
The exact converted shares of one exposure and kind are summed and quantized once
to the exposure currency minor unit (half even); that total is compared with the
declared amount and is the native settled amount in the projection. The cash
movements of the returns follow the same rule (`docs/numerical-contracts.md`). A missing
accepted rate stays a gap; later market FX cannot change that principal. Only a
settlement dated on or before the cutoff of a selected cost adds that gap; the
undated consistency check skips the comparison without a gap. A settlement without
financial effect needs only its space. Validation reports the defect of the
smallest actual identifier first.

For a goal, `funded` is outstanding backing once per target. Amounts use the
target currency; a goal without a target amount uses the reporting currency, and
its gap is "goal target missing". An allocation in the target currency needs no
rate. Other allocations convert with the context rates, and a missing rate adds
the gap "goal assignment FX SRC/DST" and hides `needed`, `overfunded` and
`ratio`. An allocation with zero outstanding money is skipped. The context
reporting currency must equal the funding reporting currency.
`needed = max(target - funded, 0)`, `overfunded = max(funded - target, 0)`.
`ratio = funded / target` requires a positive known target. Incomplete backing
remains a coverage gap. A positive funding shortage adds the gap "funding
shortage", because `funded` counts assigned money that is not fully backed.
Shared references do not create another wealth position.

Subscription cost separates paid actuals, the calendar charges of the period and
monthly normalization. The scheduled view lists every calendar slot of the period,
also a slot that is already paid; the actual view is separate. Paused/skipped slots
do not add a charge. The nominal slot date selects the price term and is the reported
date; a moved due date changes neither. A price term or recurrence term with financial
effect (active or archived) counts, a trashed one does not, also in the overlap check.
A recurrence rule that is not active (trashed or archived) gives an unknown scheduled
range and a gap, because the calendar expands only active rules; archived recurrence
terms do the same.
Monthly normalization is dated at the earlier of the cutoff and the period end. If all
terms ended before that date, it is a known zero; a hole between terms or a start
after that date is a gap. Access days use
the union of supplied intervals, so overlap cannot add days twice. Active trial
normalization is zero. Daily/weekly normalization uses the Gregorian mean month
`146097/4800` days; it is an explanatory rate, not the next billing amount.
An actual link without financial effect, and a link of another subscription, is checked
for identity and space only. A link of the evaluated subscription must point to an
effective expense, fee or refund; when the subscription names a counterparty, the actual
must name the same one, and a subscription without a counterparty accepts any.
Discovery drops charges that an effective subscription actual link already owns. It groups
the rest by merchant and native currency and splits each group into amount clusters: a charge
starts a new cluster when it is more than four times the smallest amount of the current cluster,
so a variable price stays together and a one-off purchase of a very different size does not.
A cluster needs at least three distinct charge dates and a stable calendar cadence. When a one-off
purchase of a similar size breaks the cadence of the cluster, the cadence is read from the longest run
of dates that has one, if that run holds more than half of the dates; the candidate keeps only the
charges of that run. Charges on the same date count once for the cadence and all stay in the candidate. A monthly series sits on its
largest observed day, or on the last day of a month that is shorter. Clusters of one merchant
with the same cadence give one candidate, so a dismissal keeps one identity. The candidate keeps
low/median/high charge values; the median of an even count is the exact midpoint of the middle
pair and is not rounded to minor units. Every candidate is uncertain. A candidate does not create
or cancel a subscription.

## Cards, debts and deposits

For a card's signed balance `b`, `debt = max(-b, 0)` and `credit = max(b, 0)`.
A statement balance and minimum payment use the currency entry precision, both
have one currency, and the minimum payment cannot exceed `debt`, so a statement
in credit allows only a zero minimum.
A reviewed funded purchase reassigns backing to the repayment reserve once.
Repeated requests for one actual are separate partial reserves, and the actual caps their total. A retry against a stale read fails the basis check.
Principal payment consumes reserve and creates no new expense. Refund, credit,
fee, old debt and funding shortage remain separate. Same-currency payment has
balanced liquid-cash/card principal sides. Foreign payment has separate parts
with accepted conversion evidence and native caps. Atomic acceptance rechecks
the complete funding read.

Debt accrues `principal * annual rate * year fraction` over each economic segment.
Opening, cutoff, rate changes and settlements create boundaries. Start is included
and end is excluded. Settlements apply before accrual on their financial day;
noncash reductions precede cash payments at a shared date. Principal, interest
and fee portions remain separate and linked actual portions have global caps.
A foreign payment converts its actual total once to the debt currency at minor-unit
precision. The rounded total is allocated to principal, interest and fees by largest
remainder of the exact portion conversions; ties go to principal, interest, then fees.
Balanced card principal resolves the debt's explicit linked liability unit.
Local and portfolio-wide claims must fit both the component and that unit side.
Overpayment is credit: a principal, interest or fee portion paid above what was
owed is clamped at zero and the excess joins the overpayment credit, so no owed
portion is negative and later accrual starts from zero. A waiver/write-off cannot
exceed the amount owed. Missing rate intervals fail unless the request explicitly
selects interest-free terms.
Dated fee charges add to the fee portion on their financial day, before that day's
settlements. A fee earns no interest, so a charge does not start or split an
accrual segment. A fee dated before opening, in another currency or beyond entry
precision fails. A debt result captures the opening date, settlement dates and
amounts, actual parts, rates, accrual policy, day count, initial fees, fee charges
and the event movements that bound actual portions.
A debt or deposit that opens after the cutoff returns no value and a `not yet open`
gap with its identity. Only more than 36600 elapsed days fails.
A trashed debt or deposit returns an `inactive` gap with its identity after scope checks
and before settlement, actual-link and term validation. A trashed settlement is not
checked for date or currency.

Payoff scenarios pay minimums first, then use avalanche, snowball or a complete
explicit priority. Stable debt IDs break ties. Avalanche ranks an interest-free
loan at rate zero, whatever its terms say. Pauses stop proposed payment, not
interest. Interest accrues over the open segment of each loan. A segment ends
only at a payment or an accepted settlement of that loan, so a request, fee or
settlement date of another loan, or one that changes no balance, never changes
30/360 interest. A positive payment first posts the accrued interest rounded
half-even to the currency minor unit; a date without a payment does not round,
so sub-minor interest still carries. Recorded fees dated after the cutoff and
scenario fees on the same date add up. A fee date must be after the cutoff and
not after the last request date, a budget date must be a request date, and a
loan must be owed, active and open at the cutoff; otherwise the request fails
and the error names the debt. Accepted future settlements apply before
proposals. The budget of a request date includes the accepted payments dated on
it, converted with the captured multiplier: proposals can spend only what is
left, never below zero, and minimums above that remainder are infeasible.
Payoff credit is the debt position overpayment plus credit from
accepted settlements. Mixed-currency budgets hold captured multipliers
constant. Negative amortization is set when principal plus interest after the
proposed payments is above its value at the previous request date (the cutoff
at first) once accepted reductions are added back; fees and non-request dates
do not change it. Infeasible minimums, a missing budget and horizon exhaustion
remain explicit. A missing budget or infeasible minimums stop the run with only
that gap; the outcome then shows the state at the stop date, and later accrual,
settlements and fees do not apply. Horizon exhaustion is reported only after the
run has processed every date.
Exact balances decide allocation and completion; rounded money fields are
displays. Avalanche is an ordering rule, not an optimality proof under
arbitrary fees.

Installments floor equal principal shares to minor units and put the residual in
the last installment: `100 -> 33.33, 33.33, 33.34`. `schedule` takes separate `interest` and `fees` arrays
and each line carries both; the line total is principal plus interest plus fees.
Interest and fees must use entry precision. A purchase below one minor unit per
installment fails with `invalidValue("installment equal share")`, because the lines
could not become obligations with a positive due amount. Principal obligations
must be payable, financially effective and owned by the agreement
(`.installment` with the agreement id); `.independent`, debt-owned and other-agreement
obligations fail with `invalidValue("installment principal owner")`. Listing one
obligation in two agreements is not checked by one agreement.
Cancellation does not waive the principal. Annuity amortization takes an explicit
effective period rate `i`, principal `P` and period count `n`:
`payment = P * i * (1+i)^n / ((1+i)^n - 1)`, or `P/n` when `i = 0`. The rate has
at most 12 decimals; more decimals fail with `outOfRange("amortization rate scale")`.
The power `(1+i)^n` is held as a fixed-point number of 60 fraction digits, rounded
after each product. The relative payment error stays below `1e-40`, far under the
minor unit that rounds the payment. Regular payments and per-period interest use native minor-unit rounding; the last
payment settles the remaining principal and interest. Fees stay separate. The
period rate is not an inferred annual APR.

Deposit simple interest is `sum(balance * rate * year fraction)`. Net accrued
interest joins capital only on supplied capitalization boundaries.
At each boundary the credited net interest is rounded half-even to the currency minor
unit and the remainder stays in the exact accrued carry, so the terminal value keeps
the total net interest. Gross interest and tax stay exact.
A boundary capitalizes under the term in force on the day before it, which is the term
of the segment it ends. The capitalization grid counts from the deposit opening date,
not from the start of the term that introduces the schedule.
`user tax = gross segment interest * user rate`. Terms, flows and capitalization
dates split segments. Missing intervals, excessive withdrawal or prohibited early
close fail, and so does an early-close fee above balance plus net accrued interest. A prohibited term also rejects a withdrawal dated before maturity under
that term; a fee or replacement rate applies to a close only. Early-close terms can impose a fee or replace the scenario rate. A
close request at or after maturity is not an early close: the scenario reports
`earlyClose == false` and no fee.
An estimate does not record received interest. `DepositCalculationInput.events` holds the ledger events of the received-interest links, and `DepositEngine.evaluate` calls `DepositAgreement.validateReceivedInterest` with the deposit dates before it returns any result, also for an inactive or not-yet-open deposit.
Each link must name an interest component of a supplied event; the component and its event need financial effect and the agreement space. A link to a missing component fails with `missingReference("deposit received interest")`, a wrong purpose or a removed component fails with `invalidValue("deposit received interest")`, and an event dated before the opening date or after the maturity date fails with `outOfRange("deposit received interest date")`. The links never change the amounts. The captured inputs hold the events that carry a link, and the deposit dates, principal, close-early flag, cash flows and term values.

ACT/365 Fixed uses actual days/365; ACT/360 uses actual days/360.
Named 30/360 policies use adjusted endpoint days: ISDA bond basis, European 30E
and US/SIA 30U with end-of-February rules. These policies are distinct. Do not
divide a non-additive 30/360 segment into daily approximations.
A deposit policy with 30U/360 accepts only simple interest or monthly and yearly
capitalization, because daily, weekly and interval segments would split a non-additive
count.

## Holdings, valuation and wealth

Dated holdings reduce quantities after the position anchor and reject overselling.
A split multiplies quantity and preserves total cost. A split or conversion
ratio is an exact decimal of at most 38 digits, and a result that cannot be
represented exactly fails with a precision loss instead of rounding. A reverse
split by a non-terminating ratio, such as 1 for 3, is a quantity adjustment
decrease with a basis treatment. Conversion and quantity
adjustment need explicit cost treatment. A quantity adjustment names the one
position it changes; a holding or cost history ignores an adjustment for another
position. A distribution is an amount per unit. A holding reports each
distribution as a dated exact value: the quantity held at the start of that day
times ownership times the per-unit amount, and none when that quantity is zero.
Distributions are separate cash values; they do not add quantity or external
contributions. Ownership remains explicit.

Dates carry no time of day, so one date has a fixed order. Corporate actions
apply first to the quantity held at the start of the day. Then acquisitions and
transfers in apply, then disposals and transfers out; the record ID is only the
last tiebreak inside a group. A split, conversion or quantity adjustment for one
position on one date is ambiguous because their order changes the result, so a
second one on that date fails as an invalid value.
Cost history follows the same rule: corporate actions, then opening lots, then
all buys, then all sells, with the record ID as the last tiebreak inside a group.
A sell on a date may draw from a lot bought on that date, and the average cost
of a sell never depends on the order of IDs.
The history inventory lists only lots with remaining quantity: a lot that a sell
closes leaves it, and the disposal result of that sell still shows the lot with
quantity zero. A disposal copies only the lots it draws from, so the cost of an
evaluation grows with the trades and the open lots, not with every lot ever
bought. The calculation context, not the inventory, carries the input evidence
of the history.
At the position anchor the known costs of the held lots must equal the position
cost; when a lot cost is unknown, the known costs must not exceed it and the
history reports the cost gap. A position without a cost states no check.
The lots of a buy trade follow the same rule against gross plus fees: equal when
every lot cost is known, and not above it when one is unknown. An active lot
bought after the anchor needs a buy trade with financial effect. These lot,
trade cash and disposal date checks apply only to records dated on or before the
cutoff, so a later incomplete record does not fail an earlier calculation; links,
owner and scope checks still cover every record.

Each supplied movement cost, adjustment cost and basis treatment must be keyed by
an effective record of the right kind in the same input: a movement, a quantity
adjustment increase of the position, and a conversion or a quantity adjustment
decrease of the position. A key that matches none fails as an invalid value
instead of being dropped. The supplied values are part of the captured input
evidence of both the holding and its valuation.
A movement that states a cash event needs that event in the holding input. The
event must have financial effect and the date of the movement, and its principal
cash must move out for an acquisition and in for a disposal. A transfer states
no cash event. When the position states an account, the principal and fee cash
movements of its movements and trades must belong to that account through the
supplied account units. `CapitalReconciliation.requireMatching` fails with a
conflict when a holding and a cost history of one position at one date report
different quantities.
The retained evidence of every capital calculation that reads ledger events
includes each event, component and account movement with its revision and
amount, because those movements decide settlement and trade checks.
A movement dated before the anchor or owned by another position fails the
evaluation only when it has financial effect; a trashed stray movement is
ignored.

A supplied movement or adjustment cost is a non-negative money amount in the one
cost currency of the position; another currency or a scalar unit fails. A
disposal or transfer out that brings the quantity to zero removes the whole
basis and reports no cost gap; a supplied cost that differs from the known basis
fails. When a decrease supplies no cost, the average policy reduces the known
basis in proportion to the quantity; the FIFO and selected-lot policies keep the
basis unknown with a gap because a holding has no lot data.

A quantity adjustment decrease uses the same basis treatments as a conversion
(preserve, fraction, replacement or unknown); without one the basis is unknown
and the gap "unknown adjustment basis" is reported. A quantity adjustment
increase adds its supplied cost to the basis, and on an empty position it adopts
that cost. A movement is an acquisition, disposal, transfer in or transfer out;
a quantity change from a corporate event is a quantity adjustment action.

Cost history starts at `initialAsset`, the asset of the lots when they were
acquired. Effective actions up to the cutoff, in date order, must follow the
conversion chain from that asset (A to B, then B to C); an action of any other
asset fails as an invalid value. Every action of one date belongs to the asset
held at the start of that date, so a distribution of the old asset on the date
of a conversion is valid whatever the record IDs. Trashed actions and actions
after the cutoff are not checked. A conversion dated while the history holds no
positive quantity changes no lot and needs no reviewed lot adjustment; it still
moves the asset chain. A quantity adjustment dated then is skipped only when it
has no reviewed lot adjustment; a reviewed one is applied, so the review decides
whether the quantity may change. A cutoff before the position anchor fails as
an out-of-range value.

A conversion or quantity adjustment changes lots only through a reviewed lot
adjustment for an effective action. A split and a distribution take no reviewed
lots; history rejects them. Every replacement lot is acquired on or before the
action date, and a lot ID that already exists keeps its acquisition date.

FIFO consumes oldest lots with stable ID ties. Specific-lot disposal must conserve
the sold quantity. Average cost is total basis/total quantity and exists only
when every held lot has a known cost; physical quantity reduction uses FIFO.
When a lot cost is unknown, the average is undefined: the disposed basis and
gain are unknown, the lots the disposal touched become unknown, and the lots it
did not touch keep their known cost. Partial cost stays exact:
`1 sold from 3 costing 100 -> disposed basis 100/3, remaining basis 200/3`.
`net proceeds = gross proceeds - sale fees`; `gain = net proceeds - disposed basis`.
Unknown opening basis makes gain unknown. History resolves accepted trade cash
and prevents another trade from reusing it. Pure lot transforms alone do not
establish an accepted cash link.

Valuation selects a live dated quote under source age, observation and expiry
rules. `owned value = quantity * ownership * unit price`. A zero owned quantity
values to zero in the reporting currency without a quote and without a gap. Provider quotes need
an explicit maximum age. Equal-priority conflicting prices fail. Missing/stale
price or FX is unavailable. Portfolio allocation requires complete positive total
value and target weights summing to one. Every target asset needs a valuation, and the caller lists
each held asset that has no valuation in `unpriced`. Either case gives a gap and no weights:
`weight = value / total`, `difference = weight - target`,
`rebalance value = total * target - value`.

Economic net worth is `signed cash + owned assets + receivables - distinct debt`.
Explicit economic identities reduce linked account/debt/position representations
once; an identity with a value in any representation is not missing. Conflicting duplicate values fail. Funding and goals add no wealth. Negative
wealth is valid. Missing valuations retain a known subtotal and a gap. An adapter
must supply valid economic links; an identity label is not access authorization.

## Returns, scenarios and insights

TWR requires valuations around external flows and consecutive boundaries:
`next opening = prior closing + external flow` in native currency.
`TWR = product(closing before flow / opening) - 1`. Each growth factor is exact;
the running product is quantized to 20 decimals, half-even, after every period,
so 4096 flowed periods stay inside the rational digit limit. The result retains
the policy and whether any period rounded; a terminating product never rounds.
Opening valuation is positive; closing valuation is nonnegative. Flows do not become investment gain. A period
that ends after the calculation cutoff and a cash flow dated after it make the
return unavailable in every currency, before any conversion.

MWR aggregates investor-signed flows by date. Contributions are negative;
withdrawals and terminal liquidation are positive. With `t = elapsed days/365`,
solve `sum(cash flow / (1+r)^t) = 0`, `r > -1`. Normalize exact daily amounts before
the binary numerical boundary. The caller supplies a positive evaluation-error
bound for coefficient quantization, conversion, powers and accumulation. Only a
pattern with exactly one sign change in the date-ordered net flows has the stated
conditional uniqueness result. Ambiguous
patterns, uncertain signs and missing verified brackets do not become a unique
return. See [the numerical contract](numerical-analytics.md).

Growth scenarios use explicit beginning/end flows and periodic assumptions:
`opening = prior capital + beginning flow`, `gross = opening * (1 + return)`;
`fee = fixed fee + gross * fee fraction`;
`tax = max(gross - opening - fee, 0) * user tax fraction`;
`closing = gross - fee - tax + ending flow`.
Real capital divides nominal capital by the cumulative inflation factor. After
every period the closing capital and the cumulative inflation factor are
quantized to 20 decimals, half-even, so a path of up to 4096 periods stays inside
the exact-number limits. Each growth point records `stateRounded`, and the
scenario retains the quantization policy. A terminating product such as
1.10 * 1.05 is never rounded. A period whose opening capital or closing capital would be negative stops the path: the scenario keeps the earlier points, records a depletion with the cause (`withdrawal` or `costs`) and the gap `withdrawal exceeds capital: period N` or `costs exceed capital: period N`, counted from 1. A negative initial amount, a currency mismatch and a non-increasing date still throw. These paths do not record actual gains, interest
or user tax payments.

Earning equivalents combine matched jobs by total income and total hours.
`income periods = cost / income`; `work hours = cost * hours / income`;
`saving periods = remaining need / positive observed saving pace`.
The ratios retain their periods. A saving-period ratio is not a target date.
Missing/nonpositive denominators are unavailable; refund surplus is a credit.

CPI alignment uses compatible positive series indexes:
`target amount = base amount * target index / base index`.
PPP uses its declared purpose and local-per-international factor:
`international amount = local amount / factor`. Neither basket CPI nor PPP proves
a particular item's price or supplies an accepted bank exchange rate. A CPI
observation period that ends after the calculation cutoff, or a PPP benchmark year
above the cutoff year, makes the alignment unavailable.

Statistical comparison requires the complete `StatisticalMetricContract` before
arithmetic. Empirical weighted ranks keep strict below, equal and above shares
separate. Threshold data yields approved bands, without interpolation or guessed
tails. Matched population bounds multiply rank bounds and round display endpoints
outward to source resolution. A confidence interval needs separate source evidence.
Saved exact values and intervals remain typed. Unknown publication instants stay
unknown. See [fact calculation rules](insights/calculation-rules.md).

## Reports, cash age and life tools

Report totals and drill-down use the same component/split selection for accounts,
categories, descendant categories, tags, counterparties, contexts, purposes,
currency and date role. Account shares conserve each selected component.
`FinancialReport.drillDown` lists one source per component and split in row order: the
event, component, optional split, the original amount (split amount or component amount)
and `share`, the sum of the row shares. The selected amount is `original * share`.
`net spending = expense - refund`; `savings = income - net spending`.
`average daily spending = net spending / elapsed days`, where elapsed days run from the
period start through the earlier of the period end and the cutoff. It is unavailable
when the cutoff is before the period start.
`cash inflow` and `cash outflow` use the selected signed native movements, converted
with the reporting read. Each is scaled by `split amount / component amount` and
the context attribution factor. `net cash flow = cash inflow - cash outflow`.
This cash calculation does not reuse the economic account-share weight: balanced
principal cash -40/card +40 has global net cash flow zero, while a cash-only view
has -40 and zero expense. Each row has optional signed `cashFlow`; missing cash
FX leaves it unavailable and adds a gap. Grouping uses these same row amounts.
A group total skips rows with an unknown value or cash side; `unknownValueRows` and
`unknownCashRows` count them, so a caller can tell a partial group total.
`FinancialReport.flowTotalsComplete` is true when every income, expense and refund
row has a value and a date. A cash-rate gap, or a gap on a row that is none of
these (for example a transfer principal without a rate), does not clear it.
Savings rate requires positive known income and `flowTotalsComplete`. Relative
period change requires positive known previous spending, `flowTotalsComplete` in
both reports and no `report-future-period` gap in either report. A selected event with a missing requested date
creates a gap. Both its financial date and selected report date must be on or
before cutoff. An earlier bank date cannot include a future financial actual.
An event that selection excludes does not reduce coverage.
A report validates only the links its query can use: tag links of selected tags and
context links of selected contexts (target existence and the apportionment cap). A stale
link of another tag or context cannot fail the report. Unique ids and space checks stay global.
Selecting a tag or context whose record is trashed fails with `invalidState`; a trashed
context link is ignored.
Full-reference contexts are overlapping views; they do not multiply global cost.
Report totals are exact and unquantized; the practical row limit is in "Resource limits".
Apportioned context shares have caps. A share is an amount in one currency: it covers only the components of the event in that currency, the shares of one currency may not exceed those components together, and a component in another currency gets a share of zero, so it gives no row and no rate gap. Comparison retains both selected bases.
A comparison needs the same selection, date basis and reporting currency, and the
previous period must end before the current period starts. Unequal period lengths
are allowed; `sameDuration` reports the difference. Merged gap ids carry a
`previous:` or `current:` prefix, so the comparison alone names the incomplete side.
`FinancialReport.read` retains the full typed request. A period comparison retains
`previousContext` and `currentContext`, including different as-of cutoffs and FX
observations, rather than replacing the previous conversion evidence.

Cash retention replays FIFO receipts per account-currency unit. Only units whose
account and unit have financial effect and whose account is liquid funding
participate (a credit account never does, even with an explicit liquid funding policy); credit accounts and trashed records add no lots, deficits, gaps or
summaries, and a transfer to such a unit leaves the cash system. Openings are
anchors with unknown receipt origin. The replay covers events up to the window
end, so remaining lots, deficits and balance gaps are as of the window end, and an
opening dated after the window end is not applied (gap `opening after window end`).
A later receipt first clears a deficit. Within one financial day the replay
orders receipts first, then principal transfers, then spending; each class is
ordered by event recorded time, then event ID bytes, then movement ID bytes. A
spend entered before a same-day receipt is therefore funded by it, and the result
does not depend on entry order. A zero movement moves no cash and is skipped. The default spending purposes are expense, fee and interest; a retained deposit is not one, because its cash left with its deposit exposure.
Transfers preserve source age; accepted FX scales fragments exactly. A transfer
with more than one leg on a side needs a complete reviewed allocation or remains unknown. Reviewed weights fix only the amounts per leg: the lots
taken from the source legs are pooled oldest first, and each destination leg receives its weight share of every
pooled lot, so no leg identifier decides which lot goes where. A reviewed
weight that no replayed transfer used (trashed event, after the window end) adds the gap
`unused transfer weight`; a weight for a movement that is not a principal movement throws.
`weighted age = sum(known consumed amount * financial age) / known consumed amount`.
Native currencies remain separate. Unknown origin (`unknownConsumed`) and
spending that no earlier cash covered (`unmatchedConsumed`, origin `unmatchedSpending`)
remain separate amounts and gaps; a later receipt clears the deficit but not the record. Gaps use the same eligibility as the summaries: a consumption
gap (`unknown consumption origin`, and `missing opening` for a spent unit) exists only for spending inside
the window with a spending purpose. The origin of a lot is typed in `remaining` and
`consumed` and adds no gap until the lot is consumed in the window. Balance facts
(`unmatched spending`, `missing opening` for a unit without an opening that holds cash or a deficit, `opening deficit`, `opening after window end`) stay unfiltered. A refund is a new receipt. This describes past cash
history; it does not reserve cash or forecast the time to fund a goal.

Work pay uses effective fixed/hourly/piece terms, unpaid breaks, explicit overtime
and user deductions. Hourly gross is
`base rate * (regular hours + overtime hours * multiplier)`;
`net = gross * (1 - user deduction rate)`.
Paid time is whole milliseconds, rounded half-even from the shift timing, so a span below half a millisecond pays zero hours and no exact value comes from binary noise. Quantities must match the pay basis. Hourly pay accepts no pieces and no fixed periods. Fixed pay needs positive fixed periods and accepts no pieces and no overtime. Piece pay needs positive pieces and accepts no fixed periods and no overtime. A violation fails with `invalidValue("fixed pay periods")`, `invalidValue("piece count")` or `invalidValue("unused work quantity")`. Effective shifts of one job must not overlap. Intervals are half open, so a shift may start when another ends, and a zero-length shift never overlaps. Overlapping shifts fail with `invalidValue("overlapping work shifts")`, because paying both would invent pay.
Business allocations validate every client and actual cap. A client must be an effective counterparty with the client role. A refund allocated as expense reduces expenses on a cash basis. If expenses become negative, the result carries the gap `business-net-negative-expense`, and a positive-profit tax base uses `income - max(expenses, 0)` so that a refund never raises a tax estimate. A business tax choice whose rule is removed is skipped. A rule that does not cover the period end adds zero tax and the gap `business-tax-rule-not-effective`. Both rule records stay in the captured inputs. `LifeCalculationEngine.tax` still throws for a rule that is not effective on the given date. Income, expense,
reimbursement and asset purchase stay distinct. User tax uses a selected income,
positive profit or manual base. Estimates are not statutory filing calculations.

Bills reconcile original expense, personal consumed share, participant receivables,
dated actual reimbursements, forgiveness and disputes. Receivable debts are
resolved explicitly. A reimbursement reduces the receivable and adds no income.
Inactive relations do not consume an actual cap. Shopping estimates use
`(quantity * price - discount) * (1 + user tax rate)`; excessive discount fails. A user tax rate and a manual tax rate are fractions from 0 to 1. A shopping calculation needs every item that the list links. An item that the list does not link is ignored when it is removed, and fails with `missingReference("shopping list items")` when it is effective. More than 10000 items fail with `outOfRange("shopping items")`. Estimated items and gaps follow the item id.
Habit avoidance sums stated estimates over recorded avoided slots. Unknown slots
break streaks and coverage. A consumed link is evidence, not a new movement.
Warranty status follows the supplied date range and states no legal coverage. The days remaining are zero on the last covered day and positive before it. An expired, not started, open ended or inactive warranty reports no days.

A bill whose actual expense is dated after the cutoff is valid input. The result has no value and the gap `bill-future-actual`; the other bill checks still run.

`LifeCalculationEngine.validateBillPortfolio` checks several bills together. Bill ids must be unique. For each receivable Debt, the effective share amounts of all supplied bills must not exceed the Debt principal. For each repayment component, the converted claims of the received settlements of all supplied bills must not exceed the component amount. Claims by Debt settlements against the same component stay with the debt portfolio engine. A single-bill calculation keeps its per-bill checks. The caller that holds several bills runs the portfolio check before it accepts a share.

Bill validation checks the space and bill identity of every supplied share, including removed ones; a removed share of another bill fails with a missing-reference error. An effective settlement that names a removed share fails with `invalidValue("bill settlement share")`, so a user removes the settlement together with its share. A removed settlement is ignored.

A bill summary reports `receivedTotal` and `forgivenTotal` of the non-personal shares next to `personalCost` and `receivable`. Forgiven and received amounts leave the receivable, so `personalCost + receivable + receivedTotal + forgivenTotal` equals the sum of the converted share amounts, also after conversion to the reporting currency.

A bill received settlement and a business reimbursement accept a repayment actual with all positive movements, or a debtPrincipal component whose movements net to zero. For a bill share that links a receivable Debt with a linked position account, the claim limit of the balanced shape is the amount on that linked side. Without a linked account, and for a business reimbursement, the limit is the sum of the positive movements. Other mixed shapes fail with an invalid-value error. A Debt calculation still requires the linked liability account for a balanced principal.

When a bill settlement or business allocation needs the accepted conversion of its actual's event and that event has no eligible rate for the currency pair at its financial date, the calculation fails with `missingReference("accepted conversion basis")`. A rate dated after the event's financial date is not eligible. A currency mismatch error stays for real mismatches only.

A bill or business cap check converts each claim to the currency of the actual component at the event's accepted rate and keeps the exact sum per component. Before it compares the sum with the component limit, it quantizes the sum to the component currency's minor units with half-even rounding. The quantization applies to the aggregate claim, not to each claim.

A bill summary orders its participant rows by participant ID, then share ID, whatever the input order.

A habit calculation checks the space of every occurrence, removed ones included. A removed occurrence has no other effect. An effective occurrence must belong to the habit rule. An effective occurrence dated outside the history period is ignored. An effective occurrence inside the period on a date that the schedule does not list, for example a paused date, fails with `missingReference("habit nominal slot")`.

A consumed outcome that links an actual needs an effective event on or before the cutoff with an effective expense or fee component. An income-only event fails with `invalidValue("habit actual coverage")`. One event links at most one occurrence.

A habit slot after the cutoff counts in `upcoming`. It is not missing data: it adds no gap, and it does not break or extend the avoided streaks or add to `unknown`.

An avoided slot with neither a stated estimate nor a baseline cost adds the gap `habit-unknown-estimate`. An estimate in a currency without an accepted rate to the reporting currency adds the gap `habit-rate:<code>`. In both cases the slot still counts as avoided and adds zero to the total, so the coverage is not complete.

Local evidence matching groups stable source/account/external identity before
amount/date fingerprint candidates. Equal merchant labels only select the
merchant basis; a missing or different label keeps the candidate. Removed,
reversed and trashed observations form no candidate; removed and reversed ones
stay in their group. A group orders its observations by instant, external
revision and id, and its review flag is set when the observations carry more
than one amount or financial date. The flag describes the data only; decisions
never clear it. Explicit match/separate decisions suppress only the pairs they
name, by stable identity, so a provider refresh keeps the decision. A set of
decisions fails when a separate decision names fewer than two evidence items,
when one evidence item is matched to two events, or when one pair is both
separated and matched. Correction
links silence the whole identity. Live evidence without a non-zero amount or a
financial date is listed as not fingerprintable. Pending evidence and
candidates do not become accepted actuals. The records also hold the external
account bindings of the read. The read fails with a duplicate identity when
two active bindings claim one external account or share a record id, and with
a scope mismatch for a binding of another space. Archived and trashed
bindings do not count for uniqueness. Matching does not use the bindings; they
are captured inputs.

## Resource limits and validation evidence

| Request | Bound |
| --- | --- |
| Common captured inputs | 100000 scoped inputs |
| Budget period expansion | Default 10000, requested maximum 100000 |
| Plan cost calculation | 10000 components and 10000 variants |
| Plan actual and completion input | 10000 records per collection |
| Plan tax dependency graph | 100000 dependency edges |
| Debt/deposit horizon | 36600 elapsed days for debt accrual and deposit scenarios |
| Debt payoff | 128 loans, 4096 dates, 36600 elapsed days |
| Debt portfolio, installments, economic wealth | 4096 debts/dates/positions respectively |
| Annuity amortization | 4096 periods; period rate with at most 12 decimals |
| Deposit scenario | 4096 cash flows |
| TWR, MWR, growth and earnings | 4096 periods/flows/entries; root iterations 1...4096 |
| Empirical/threshold distribution | 100000 rows |
| Cash retention | Requested events 1...100000; 100000 total movements |
| Report read | 100000 events, tag links and context links per collection |
| Report validation and row selection | Linear: one `ReportIndex` per calculation; a descendant category match is a set lookup; cancellation is checked per event |
| Card links, business allocations, bill settlements | 100000 per collection |
| Work entries, shopping items, habit slots | 10000 per collection |
| Subscription access horizon | Fewer than 36600 elapsed days |
| Evidence candidates | 4096 observations; default 10000 candidates, maximum 100000 |

The common captured-input limit can bind before a family-specific limit. A large
request must not be interpreted as successful partial execution when it fails.

The report read bound of 100000 events is not the practical bound for exact report
totals. Report totals are exact rationals and are not quantized. Rows with distinct
split, account-share or context-share denominators (for example one category on one
account over many prime-valued purchases) make the sum exceed the 4096-digit rational
limit. One synthetic set fails at 683 rows. The report then fails with
`outOfRange("rational representation")` and returns no partial report. A
quantization boundary for report totals is a product decision that is still open.

The change retains actual commands and observed red/green scenarios in
[analytics evidence](../openspec/changes/archive/2026-10-04-complete-financial-calculations/evidence-analytics.md)
and [capital evidence](../openspec/changes/archive/2026-10-04-complete-financial-calculations/evidence-capital.md).
See also [planning formulas](../openspec/changes/archive/2026-10-04-complete-financial-calculations/planning-formulas.md),
[planning evidence](../openspec/changes/archive/2026-10-04-complete-financial-calculations/evidence-planning.md)
and [report review evidence](../openspec/changes/archive/2026-10-04-complete-financial-calculations/evidence-report-review.md).
Those focused records do not substitute for the parent repository and Simulator
gates. This inventory states no full validation count or provider coverage claim.
