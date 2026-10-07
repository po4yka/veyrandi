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
Descendant plans roll up once; cancellation excludes only the cancelled plan's
intent costs. Active descendants retain their intentions. Required surviving
payment stages still need settlement.

Plan actuals validate eligible linked components and shared actual caps.
`net cash paid = gross paid - confirmed refunds`; expense refunds reduce consumed
cost, while returned deposits reduce cash exposure. Retained deposits become
consumed cost through a separate settlement. Variance compares known consumed
cost with the selected target. Unpaid cash includes surviving commitments.
Payment does not establish fulfilment: completion requires required components,
stages and milestones, with explicit waiver/optional decisions. A cancelled plan
cannot complete. Plan comparison requires the same horizon, cost inclusion and
common calculation context, including the exchange policy. Its conservative
difference range is `[left.low - right.high, left.target - right.target,
left.high - right.low]`; paired endpoint differences are not interval bounds.
`PlanDepositSettlement` states a return or retention share against one exposure
and actual allocation. Partial and multiple payments must conserve their accepted
allocation; future returns do not reduce current exposure. Disputed amounts remain
a subset of refundable exposure, without a second subtraction. Native foreign
settlement uses the linked actual event conversion, including an exact inverse.
A missing accepted rate stays a gap; later market FX cannot change that principal.

For a goal, `funded` is outstanding backing once per target:
`needed = max(target - funded, 0)`, `overfunded = max(funded - target, 0)`.
`ratio = funded / target` requires a positive known target. Incomplete backing
remains a coverage gap. Shared references do not create another wealth position.

Subscription cost separates paid actuals, calendar-expanded future charges and
monthly normalization. Paused/skipped slots do not add a charge. Access days use
the union of supplied intervals, so overlap cannot add days twice. Active trial
normalization is zero. Daily/weekly normalization uses the Gregorian mean month
`146097/4800` days; it is an explanatory rate, not the next billing amount.
Discovery groups at least three accepted charges by merchant and native currency,
checks a stable calendar cadence, and retains low/median/high charge values.
Every candidate is uncertain. A candidate does not create or cancel a subscription.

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
