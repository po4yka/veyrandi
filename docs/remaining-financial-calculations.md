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
and scoped `CalculationInputRevision` values. Freshness requires equality of the
whole read: space, principal, store identity, store generation and access revision.
A matching generation alone does not prove freshness or access authority.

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
the cutoff. Inversion is exact. The policy can restrict source, maximum age and
manual precedence. Conflicting selected observations fail. Missing or stale FX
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
| Budgets | `BudgetPeriodEngine.periods`, `BudgetEngine.evaluate` | Periods, rules, ledger, closed bases and cash funding |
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
absent month day without moving the anchor for later periods. Expense-limit
spending uses one component/split selection and confirmed refunds. The financial
cutoff applies before any selected bank or local date:

`spending = eligible expense - eligible refund`

`capacity = period limit + prior carry`; `remaining = capacity - spending`.

Rollover is zero, positive-only or signed. A cap restricts only positive carry.
An unknown prior carry makes dependent capacity unknown. Closed periods retain
their previous basis and expose divergence after an actual correction. Cash
assignment budgets use current funding assignments and outstanding backing;
they do not convert an expense limit into available cash.

Plan unit costs use `quantity * unit price`. Low/target/high scenarios retain
missing endpoints. Tax components use an explicit component base and user rate.
Included children and included taxes do not add cost twice. Exclusive variants
cannot be selected together; hierarchy and tax cycles fail. Cash cost, consumed
cost and refundable deposit exposure remain separate. Cancelled intent can stop
future intent cost while surviving commitments remain payable.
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
declared amount and is the native settled amount in the projection. A missing
accepted rate stays a gap; later market FX cannot change that principal. Only a
settlement dated on or before the cutoff of a selected cost adds that gap; the
undated consistency check skips the comparison without a gap. A settlement without
financial effect needs only its space. Validation reports the defect of the
smallest actual identifier first.

For a goal, `funded` is outstanding backing once per target:
`needed = max(target - funded, 0)`, `overfunded = max(funded - target, 0)`.
`ratio = funded / target` requires a positive known target. Incomplete backing
remains a coverage gap. Shared references do not create another wealth position.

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
A reviewed funded purchase reassigns backing to the repayment reserve once.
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
Balanced card principal resolves the debt's explicit linked liability unit.
Local and portfolio-wide claims must fit both the component and that unit side.
Overpayment is credit. A waiver/write-off cannot exceed the amount owed. Missing
rate intervals fail unless the request explicitly selects interest-free terms.

Payoff scenarios pay minimums first, then use avalanche, snowball or a complete
explicit priority. Stable debt IDs break ties. Pauses stop proposed payment, not
interest. Intermediate dates do not round accrued interest or change the exact
liability. Accepted future settlements apply before proposals. Mixed-currency
budgets hold captured multipliers constant. Negative amortization, infeasible
minimums and horizon exhaustion remain explicit. Exact balances decide allocation
and completion; rounded money fields are displays. Avalanche is an ordering rule,
not an optimality proof under arbitrary fees.

Installments floor equal principal shares to minor units and put the residual in
the last installment: `100 -> 33.33, 33.33, 33.34`. Interest and fees are separate.
Cancellation does not waive the principal. Annuity amortization takes an explicit
effective period rate `i`, principal `P` and period count `n`:
`payment = P * i * (1+i)^n / ((1+i)^n - 1)`, or `P/n` when `i = 0`.
Regular payments and per-period interest use native minor-unit rounding; the last
payment settles the remaining principal and interest. Fees stay separate. The
period rate is not an inferred annual APR.

Deposit simple interest is `sum(balance * rate * year fraction)`. Net accrued
interest joins capital only on supplied capitalization boundaries.
`user tax = gross segment interest * user rate`. Terms, flows and capitalization
dates split segments. Missing intervals, excessive withdrawal or prohibited early
close fail. Early-close terms can impose a fee or replace the scenario rate.
An estimate does not record received interest.

ACT/365 Fixed uses actual days/365; ACT/360 uses actual days/360.
Named 30/360 policies use adjusted endpoint days: ISDA bond basis, European 30E
and US/SIA 30U with end-of-February rules. These policies are distinct. Do not
divide a non-additive 30/360 segment into daily approximations.

## Holdings, valuation and wealth

Dated holdings reduce quantities after the position anchor and reject overselling.
A split multiplies quantity and preserves total cost. Conversion and quantity
adjustment need explicit cost treatment. Distributions are separate cash values;
they do not add quantity or external contributions. Ownership remains explicit.

FIFO consumes oldest lots with stable ID ties. Specific-lot disposal must conserve
the sold quantity. Average cost is total known basis/total quantity; physical
quantity reduction uses FIFO. Partial cost stays exact:
`1 sold from 3 costing 100 -> disposed basis 100/3, remaining basis 200/3`.
`net proceeds = gross proceeds - sale fees`; `gain = net proceeds - disposed basis`.
Unknown opening basis makes gain unknown. History resolves accepted trade cash
and prevents another trade from reusing it. Pure lot transforms alone do not
establish an accepted cash link.

Valuation selects a live dated quote under source age, observation and expiry
rules. `owned value = quantity * ownership * unit price`. Provider quotes need
an explicit maximum age. Equal-priority conflicting prices fail. Missing/stale
price or FX is unavailable. Portfolio allocation requires complete positive total
value and target weights summing to one:
`weight = value / total`, `difference = weight - target`,
`rebalance value = total * target - value`.

Economic net worth is `signed cash + owned assets + receivables - distinct debt`.
Explicit economic identities reduce linked account/debt/position representations
once. Conflicting duplicate values fail. Funding and goals add no wealth. Negative
wealth is valid. Missing valuations retain a known subtotal and a gap. An adapter
must supply valid economic links; an identity label is not access authorization.

## Returns, scenarios and insights

TWR requires valuations around external flows and consecutive boundaries:
`next opening = prior closing + external flow` in native currency.
`TWR = product(closing before flow / opening) - 1`. Opening valuation is positive;
closing valuation is nonnegative. Flows do not become investment gain.

MWR aggregates investor-signed flows by date. Contributions are negative;
withdrawals and terminal liquidation are positive. With `t = elapsed days/365`,
solve `sum(cash flow / (1+r)^t) = 0`, `r > -1`. Normalize exact daily amounts before
the binary numerical boundary. The caller supplies a positive evaluation-error
bound for coefficient quantization, conversion, powers and accumulation. Only a
conventional sign pattern has the stated conditional uniqueness result. Ambiguous
patterns, uncertain signs and missing verified brackets do not become a unique
return. See [the numerical contract](numerical-analytics.md).

Growth scenarios use explicit beginning/end flows and periodic assumptions:
`opening = prior capital + beginning flow`, `gross = opening * (1 + return)`;
`fee = fixed fee + gross * fee fraction`;
`tax = max(gross - opening - fee, 0) * user tax fraction`;
`closing = gross - fee - tax + ending flow`.
Real capital divides nominal capital by the cumulative inflation factor. These
paths do not record actual gains, interest or user tax payments.

Earning equivalents combine matched jobs by total income and total hours.
`income periods = cost / income`; `work hours = cost * hours / income`;
`saving periods = remaining need / positive observed saving pace`.
The ratios retain their periods. A saving-period ratio is not a target date.
Missing/nonpositive denominators are unavailable; refund surplus is a credit.

CPI alignment uses compatible positive series indexes:
`target amount = base amount * target index / base index`.
PPP uses its declared purpose and local-per-international factor:
`international amount = local amount / factor`. Neither basket CPI nor PPP proves
a particular item's price or supplies an accepted bank exchange rate.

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
`net spending = expense - refund`; `savings = income - net spending`.
`cash inflow` and `cash outflow` use the selected signed native movements, converted
with the reporting read. Each is scaled by `split amount / component amount` and
the context attribution factor. `net cash flow = cash inflow - cash outflow`.
This cash calculation does not reuse the economic account-share weight: balanced
principal cash -40/card +40 has global net cash flow zero, while a cash-only view
has -40 and zero expense. Each row has optional signed `cashFlow`; missing cash
FX leaves it unavailable and adds a gap. Grouping uses these same row amounts.
Savings rate requires positive known income; relative period change requires
positive known previous spending. A selected event with a missing requested date
creates a gap. Both its financial date and selected report date must be on or
before cutoff. An earlier bank date cannot include a future financial actual.
An event that selection excludes does not reduce coverage.
Full-reference contexts are overlapping views; they do not multiply global cost.
Apportioned context shares have caps. Comparison retains both selected bases.
`FinancialReport.read` retains the full typed request. A period comparison retains
`previousContext` and `currentContext`, including different as-of cutoffs and FX
observations, rather than replacing the previous conversion evidence.

Cash retention replays FIFO receipts per account-currency unit. Openings are
anchors with unknown receipt origin. A later receipt first clears a deficit.
Transfers preserve source age; accepted FX scales fragments exactly. Ambiguous
mixed transfers need a complete reviewed allocation or remain unknown.
`weighted age = sum(known consumed amount * financial age) / known consumed amount`.
Native currencies remain separate. Unknown origin and unmatched spending remain
separate amounts and gaps. A refund is a new receipt. This describes past cash
history; it does not reserve cash or forecast the time to fund a goal.

Work pay uses effective fixed/hourly/piece terms, unpaid breaks, explicit overtime
and user deductions. Hourly gross is
`base rate * (regular hours + overtime hours * multiplier)`;
`net = gross * (1 - user deduction rate)`.
Business allocations validate every client and actual cap. Income, expense,
reimbursement and asset purchase stay distinct. User tax uses a selected income,
positive profit or manual base. Estimates are not statutory filing calculations.

Bills reconcile original expense, personal consumed share, participant receivables,
dated actual reimbursements, forgiveness and disputes. Receivable debts are
resolved explicitly. A reimbursement reduces the receivable and adds no income.
Inactive relations do not consume an actual cap. Shopping estimates use
`(quantity * price - discount) * (1 + user tax rate)`; excessive discount fails.
Habit avoidance sums stated estimates over recorded avoided slots. Unknown slots
break streaks and coverage. A consumed link is evidence, not a new movement.
Warranty status follows the supplied date range and states no legal coverage.

Local evidence matching groups stable source/account/external identity before
amount/date/merchant fingerprint candidates. Conflicting revisions need review.
Explicit match/separate decisions and correction links suppress new suggestions.
Pending evidence and candidates do not become accepted actuals.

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
| TWR, MWR, growth and earnings | 4096 periods/flows/entries; root iterations 1...4096 |
| Empirical/threshold distribution | 100000 rows |
| Cash retention | Requested events 1...100000; 100000 total movements |
| Report read | 100000 events, tag links and context links per collection |
| Card links, business allocations, bill settlements | 100000 per collection |
| Work entries, shopping items, habit slots | 10000 per collection |
| Subscription access horizon | Fewer than 36600 elapsed days |
| Evidence candidates | 4096 observations; default 10000 candidates, maximum 100000 |

The common captured-input limit can bind before a family-specific limit. A large
request must not be interpreted as successful partial execution when it fails.

The change retains actual commands and observed red/green scenarios in
[analytics evidence](../openspec/changes/archive/2026-10-04-complete-financial-calculations/evidence-analytics.md)
and [capital evidence](../openspec/changes/archive/2026-10-04-complete-financial-calculations/evidence-capital.md).
See also [planning formulas](../openspec/changes/archive/2026-10-04-complete-financial-calculations/planning-formulas.md),
[planning evidence](../openspec/changes/archive/2026-10-04-complete-financial-calculations/evidence-planning.md)
and [report review evidence](../openspec/changes/archive/2026-10-04-complete-financial-calculations/evidence-report-review.md).
Those focused records do not substitute for the parent repository and Simulator
gates. This inventory states no full validation count or provider coverage claim.
