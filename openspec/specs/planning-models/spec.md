# planning-models Specification

## Purpose
Represent schedules, obligations and assigned funding without creating accepted cash effects.

## Requirements

### Requirement: Complete planning record family
The domain SHALL supply typed records for recurrence and effective terms, occurrences, obligations and coverage, subscriptions and access intervals, budgets and periods, funding and uses, savings goals, plans and variants, estimates, costs, stages, milestones, deposits and scenarios. Optional or unknown values MUST remain distinct from zero.

#### Scenario: Records retain distinct meaning
- **WHEN** a savings goal and plan reference one funding target
- **THEN** they retain the same funding identity without another cash movement

### Requirement: Planning validation and arithmetic
Pure checks SHALL reject invalid date intervals, cyclic plan references, inconsistent estimate ranges, over-allocated payment coverage and funding use. Remaining need SHALL use accepted coverage once; assignments SHALL use net eligible cash and show shortages. Calendar schedules SHALL retain their date/zone and missing-day policies.

#### Scenario: Coverage and funding limits
- **WHEN** obligation 900 has paid coverage 300 and one funding allocation 300 backs a goal and plan from cash 500
- **THEN** unpaid need is 600 and unassigned cash is 200
- **AND** overcoverage and duplicate claims to the same assigned money are rejected

### Requirement: Executable obligation calendar
The Core SHALL expand daily, interval, selected-weekday, monthly and annual schedules from a stable anchor into a bounded date window. Effective terms MUST NOT overlap. Missing dates SHALL clamp or skip as selected without phase drift. Pauses SHALL skip slots without backlog. Local times SHALL use the stored zone, earlier repeated instant and first valid missing instant, with adjustment evidence. Date-only slots MUST NOT invent an instant. Overrides and existing occurrence outcomes SHALL prevent duplicate economic slots across term revisions. Default due processing SHALL prepare obligations and draft intents, never an accepted payment. Calendar status SHALL use effective coverage, waived and cancelled amounts with actual-side limits.

#### Scenario: Stable monthly phase
- **WHEN** a monthly day 31 rule is expanded through January, February and March
- **THEN** clamp returns January 31, February last day and March 31
- **AND** skip excludes February and a pause does not change March's phase

#### Scenario: Local clock and processing
- **WHEN** a stored local clock falls in a DST gap or fold
- **THEN** resolution applies the stated policy and exposes the adjustment
- **AND** an already processed nominal slot creates no new obligation after a terms revision

### Requirement: Dated forecast execution
The Core SHALL merge accepted future movements, remaining obligations and scenario assumptions in deterministic end-of-day order. Explicit links SHALL replace assumptions by obligations and covered parts by actuals. It SHALL retain source identities, exact values, currency basis and missing coverage. The run MUST NOT change accounting or treat future income as current backing. Missing dates, opening balances or rates SHALL remain gaps. Per-currency output and reporting conversion SHALL require explicit rates.

#### Scenario: Paid stage replacement
- **WHEN** an obligation 900 is covered by an accepted future payment 300 and replaces a planned assumption 900
- **THEN** forecast cash outflow is 900, comprising actual 300 and remaining obligation 600
- **AND** repeated input identities are rejected and input order does not change the result

### Requirement: Received cash funding execution
The Core SHALL net signed eligible received balances before separating available cash and deficit. Credit and investment accounts MUST NOT supply backing. Account assignments and pool assignments SHALL share backing. Outstanding allocations SHALL subtract effective uses once and retain original assigned denomination. Missing backing SHALL block dependent proposals. Protected release and reassignment SHALL require confirmation. Deterministic proposals SHALL apply priority, explicit order and stable identity, respect minimum reserves, report shortages and support fixed, top-up, recurring and amount-by-date contribution inputs. Daily allowance SHALL include today and expose deficit separately.

#### Scenario: Shared backing and shortage
- **WHEN** eligible units hold 100 and -30 and one shared target has an outstanding assignment 50
- **THEN** available cash is 70 and unassigned cash is 20
- **AND** a proposal for 30 reports shortage 10 without changing accepted allocations

#### Scenario: Exact contribution and allowance
- **WHEN** a target needs 100 over three remaining contribution slots
- **THEN** suggestions total 100 using deterministic residual minor-unit allocation
- **AND** zero remaining days makes the allowance unavailable

### Requirement: Cross-engine read validation
The Core SHALL bind ledger generation, planning inputs, forecasts and funding to one common read identity. Linked coverage MUST reference retained actual components and effective obligations. An active link to a trashed actual SHALL require reviewed replacement before a proposed read is accepted. Derived backing MUST use ledger balances rather than a caller's replacement amount. Validation SHALL expose funding shortage without prohibiting legitimate negative account balances.

#### Scenario: Correction across domains
- **WHEN** a covered actual is trashed or corrected below its allocated coverage
- **THEN** the proposed related read requires review or rejects overcoverage
- **AND** a stale generation or access identity cannot be used for a funding or forecast proposal

### Requirement: Budget periods and spending
Core SHALL generate anchored non-overlapping budget periods and reduce selected components/splits once. Explicit exclusion wins over default inclusion; conflicting equally ranked decisions require review. Refunds reduce spending on their selected date; principal transfers are not consumption. Missing dates and rates remain gaps.

#### Scenario: Budget selection
- **WHEN** expense 100 and refund 20 enter one period with a limit 150
- **THEN** spending is 80 and remaining capacity is 70, with no duplicate split effect.

### Requirement: Budget rollover and thresholds
Core SHALL apply none, positive-only or signed rollover, cap only positive carry, recalculate subsequent periods, and retain historical closed bases with divergence. Expense-limit and cash-assignment modes remain distinct. Thresholds use exact ratios and require a positive stated capacity.

#### Scenario: Signed carry
- **WHEN** one period has limit 100 and consumption 120 under signed rollover
- **THEN** carry is -20; the next limit 100 starts with capacity 80.

### Requirement: Plan estimate and selected variants
Core SHALL roll up selected acyclic plan components and low/target/high ranges, with quantities, explicit tax bases, separate fees and reserves. Included children MUST NOT duplicate a parent amount. Exclusive variants MUST NOT be summed together. Unknown amounts and conversions remain incomplete.

#### Scenario: Estimate total
- **WHEN** two items cost 100 each and separate delivery costs 20
- **THEN** required cash is 220; a missing required price cannot claim complete zero.

### Requirement: Plan actuals and refundable exposure
Core SHALL validate global eligible actual allocation caps and derive gross paid, confirmed refund, net consumption, variance, unpaid cash and refundable exposure. Cash need, consumption and disputed exposure remain separate. Cancellation retains surviving actuals and commitments.

#### Scenario: Refundable plan
- **WHEN** transport 400, service 250 and refundable deposit 600 are selected
- **THEN** cash need is 1250, consumed cost is 650 and exposure is 600; dispute does not subtract exposure twice.

### Requirement: Plan completion and comparison
Core SHALL require explicit fulfillment of required components and paid or waived required stages before completion. Comparisons require aligned horizon, currency and included costs. Forecast assumptions and completed states MUST NOT post actuals.

#### Scenario: Required completion
- **WHEN** a required component remains unfulfilled although its payment is settled
- **THEN** completion is unavailable until fulfillment or explicit waiver is recorded.

### Requirement: Goal progress
Core SHALL derive goal progress from one shared funding target, preserve overfunding and use exact ratios only with a positive goal. Shared goal and plan views MUST NOT duplicate assignment or create income.

#### Scenario: Shared target progress
- **WHEN** a goal and plan share target 500 with one outstanding assignment 300
- **THEN** both show funded 300 and need 200; combined backing remains one assignment.

### Requirement: Subscription costs and discovery
Core SHALL separate actual, dated scheduled and normalized service costs using effective terms, access intervals and real occurrences. Local discovery needs at least three accepted same-merchant/currency charges with a recognizable interval, uncertainty and retained dismissal identity. Templates and access MUST NOT assert payment.

#### Scenario: Annual normalization
- **WHEN** an annual subscription charges 120 once in the selected year
- **THEN** scheduled cost is 120 and normalized monthly cost is 10, without twelve actual charges.

### Requirement: Current planning date eligibility
Current budget and obligation calculations SHALL exclude actual effects after the financial cutoff even when another selected date is earlier. Native global claim validation SHALL include all accepted active claims before the as-of effect filter. Forecast reporting conversion SHALL not use market observations after its read cutoff.

#### Scenario: Future actual with earlier booking date
- **WHEN** a future financial expense has a bank booking date inside the current budget period
- **THEN** it does not consume the current budget.

#### Scenario: Future payment coverage
- **WHEN** an obligation is linked to a valid future payment
- **THEN** its current paid amount excludes that payment while all claim limits remain validated.

#### Scenario: Future market observation
- **WHEN** a forecast has only a future market conversion observation
- **THEN** read construction rejects that invalid observation before calculation.

#### Scenario: Future funding claims exceed an allocation
- **WHEN** all accepted uses exceed one funding allocation, including future consumption
- **THEN** evaluation rejects the excess before current outstanding funding is projected.

### Requirement: Accepted deposit settlement denomination
Native deposit settlement claims SHALL use the retained accepted conversion evidence of the linked actual event. Current market reporting rates SHALL not change the validated native returned or retained amount. Missing accepted conversion evidence SHALL remain a calculation gap.

#### Scenario: Foreign return after a market rate change
- **WHEN** a deposit paid 300 USD receives a return of 200 EUR with accepted conversion 0.5 USD per EUR and the reporting rate is 2 USD per EUR
- **THEN** native returned principal remains 100 USD and refundable exposure remains 200 USD.

#### Scenario: Advanced reporting cutoff preserves historical settlement
- **WHEN** an actual return retains its dated direct conversion and a newer inverse observation after the actual financial date
- **THEN** advancing the reporting cutoff does not replace the accepted native settlement conversion.
- **AND** a return with only a post-event observation keeps a missing accepted conversion gap.

### Requirement: Historical card conversion evidence
Card actual validation and native coverage SHALL select the actual event's accepted conversion evidence through the actual financial date. A later reporting cutoff SHALL not replace that evidence with a post-event observation or enlarge the accepted claim capacity. A separate explicit reviewed request conversion SHALL retain its own frozen basis and date eligibility.

#### Scenario: Later inverse observation cannot enlarge card coverage
- **WHEN** a card purchase of 40 EUR posts 20 USD at its accepted rate and a later inverse observation would value 30 USD as only 30 EUR
- **THEN** assigning 30 USD against that historical actual fails its native coverage cap under the accepted event rate.

### Requirement: Global funding allocation capacity
Funding calculations SHALL validate all effective uses against each allocation's assigned capacity before excluding future consumption from its current projection. Future consumption and current releases SHALL not jointly exceed an allocation.

#### Scenario: Future consumption exceeds assignment
- **WHEN** an allocation of 300 has a future consumption claim of 400 against a valid actual of 400
- **THEN** the read fails its allocation limit today rather than becoming invalid on the payment date.

### Requirement: Ordered plan difference bounds
A comparison expressed as a low-target-high estimate range SHALL retain ordered conservative difference bounds: left low minus right high, paired targets, and left high minus right low. Paired endpoint differences SHALL not be mislabeled as an interval.

#### Scenario: Crossing plan uncertainty ranges
- **WHEN** aligned plan estimates [100, 200, 300] and [50, 190, 400] are compared
- **THEN** the difference range is [-300, 10, 250].

### Requirement: Forecast gap currency attribution
Each native currency path SHALL report a forecast gap when the gap concerns money in that currency. A missing replacement obligation SHALL belong to the currency of the assumption it should replace, and to every path when that assumption has no amount. A covered-outside-horizon gap SHALL belong to the currency of the obligation and of the covered actual. A dropped flow MUST NOT leave its native path complete.

#### Scenario: Missing replacement obligation
- **WHEN** a USD assumption names a replacement obligation that is absent from the records
- **THEN** the USD native path is partial and names the missing replacement
- **AND** the EUR native path stays complete

#### Scenario: Replaced assumption without an amount
- **WHEN** an assumption with no amount names an absent replacement obligation
- **THEN** every native path is partial

#### Scenario: Actual in another currency
- **WHEN** a EUR obligation is covered by a USD actual dated after the horizon end
- **THEN** both the EUR path and the USD path report the covered-outside-horizon gap

### Requirement: Forecast starting basis
The forecast SHALL start from the net balance of every unit with financial effect, per currency, including credit and investment units. Funding liquidity eligibility MUST NOT apply to the forecast. The result SHALL NOT be described as liquid cash.

#### Scenario: Credit liability nets against cash
- **WHEN** a bank unit holds 500 USD and a credit unit holds -200 USD
- **THEN** the USD path starts at 300

### Requirement: Forecast movement units
A forecast SHALL reject an effective movement on a unit without financial effect as a missing reference. A movement MUST NOT enter a path when the opening balance of its unit is excluded.

#### Scenario: Movement on a trashed unit
- **WHEN** an effective event moves money on a trashed unit
- **THEN** forecast evaluation fails with a missing reference

### Requirement: Forecast dispute independence
A forecast SHALL NOT compare a disputed amount with the remaining amount. Dispute does not change a forecast flow, and the calendar validates it against current coverage. The forecast SHALL still require a nonnegative disputed amount in the obligation currency.

#### Scenario: Dispute and future payment
- **WHEN** a 100 EUR obligation has disputed 100 and a linked payment dated after the cutoff
- **THEN** the forecast evaluates and the remaining 0 obligation adds no flow

#### Scenario: Wrong dispute currency
- **WHEN** the disputed amount is in a currency other than the obligation currency
- **THEN** the forecast fails with a currency mismatch

### Requirement: Planning money entry precision
User-entered money in funding and forecast records SHALL have no more fractional digits than its currency allows. This covers funding target, minimum reserve, fixed contribution, assignment and use amounts, forecast assumption amounts and the forecast balance floor. A higher-precision amount SHALL fail with precision loss when the record is made. Calculated intermediate values keep exact rationals.

#### Scenario: Sub-minor target
- **WHEN** a funding target of 1000.005 USD is made
- **THEN** construction fails with precision loss

#### Scenario: Minor-unit amount
- **WHEN** a funding target of 1000.00 USD and an assignment of 12.34 USD are made
- **THEN** both are accepted unchanged

### Requirement: Funding contribution currency
A fixed contribution policy SHALL use the currency of the funding target, or of the minimum reserve when the target has no amount. A mismatch SHALL fail when the definition is made. A top-up or amount-by-date policy without a target amount remains valid and reports "missing target amount" when used.

#### Scenario: Fixed policy in another currency
- **WHEN** a definition has target 500 EUR and a fixed contribution 50 USD
- **THEN** construction fails with a currency mismatch

#### Scenario: Top-up without target
- **WHEN** a definition has a top-up policy and no target
- **THEN** it is accepted and its contribution plan is unavailable as "missing target amount"

### Requirement: Contribution need
A zero minimum reserve SHALL NOT replace a missing target amount; the need stays unknown. Fixed and recurring policies SHALL return no suggestion when the known need is zero. A fixed or recurring suggestion keeps its stated amount and MUST NOT be capped by the need.

#### Scenario: Zero reserve and no target
- **WHEN** a top-up target has a zero minimum reserve and no target amount
- **THEN** the plan has no remaining need and reports "missing target amount"

#### Scenario: Fully funded fixed policy
- **WHEN** a target of 100 is funded with 100 and its policy is fixed 10 over three slots
- **THEN** the plan has no suggestion and remaining need 0

### Requirement: Protected reserve assignments
An assignment to a target with purpose protected reserve SHALL be protected. A proposal SHALL mark such an assignment protected without a caller flag. Acceptance SHALL reject a new allocation to such a target when its assignment is not protected.

#### Scenario: Proposal for a protected reserve
- **WHEN** a request without a protected flag is proposed for a protected-reserve target
- **THEN** the suggested assignment is protected, and releasing it needs confirmation

#### Scenario: Hand-built unprotected allocation
- **WHEN** a mutation adds an unprotected allocation to a protected-reserve target
- **THEN** acceptance fails with an invalid state

### Requirement: Funding acceptance preconditions
Acceptance SHALL fail as an invalid state "incomplete funding backing" when the candidate has a gap that the current run did not have, unless the mutation is a confirmed release without new gaps. A real shortage SHALL fail as out of range. A new allocation and a reassignment destination SHALL belong to an active funding target.

#### Scenario: New allocation without a rate
- **WHEN** a mutation adds an allocation in a currency with no reporting rate to a complete run
- **THEN** acceptance fails as an invalid state, not as a shortage

#### Scenario: Archived target
- **WHEN** a mutation adds an allocation to an archived or trashed target
- **THEN** acceptance fails as an invalid state and the records are unchanged

### Requirement: Funding acceptance during shortage
While a funding shortage exists, acceptance SHALL accept only a mutation without new allocations or reassignments whose shortage does not grow and whose account-source capacity does not shrink. A conserving reassignment is not accepted during shortage.

#### Scenario: Reassignment during shortage
- **WHEN** an account-source shortage of 50 exists and a mutation reassigns 10 to another target
- **THEN** acceptance fails with a funding shortage

#### Scenario: Release during shortage
- **WHEN** the same shortage exists and a confirmed release reduces it
- **THEN** acceptance returns the new read

### Requirement: Reserve valuation rate
The minimum reserve check SHALL value outstanding allocations with the read's dated reporting rates. The retained estimate of an assignment MUST NOT value the reserve. A reserve check MUST NOT fail because the estimate currency differs from the reserve currency.

#### Scenario: Retained estimate differs from market rate
- **WHEN** an allocation retains an estimate rate and the read has another dated rate to the reserve currency
- **THEN** the reserve check uses the read rate

### Requirement: Funding record lifecycle consistency
Funding records SHALL be rejected when an effective allocation belongs to a target without financial effect, or when an effective use belongs to an allocation without financial effect. A trashed record MUST NOT hold backing or consume an actual cap.

#### Scenario: Allocation of a trashed target
- **WHEN** an effective allocation references a trashed funding target
- **THEN** read construction fails with an invalid state

#### Scenario: Use of a trashed allocation
- **WHEN** an effective consumption references a trashed allocation
- **THEN** read construction fails with an invalid state and the actual cap is unchanged

### Requirement: Funding exchange selection
Funding and forecast conversions SHALL use the dated direct-or-inverse selection of the financial values rules. An inverse-only rate converts exactly. Non-reciprocal rates dated the same day for one pair SHALL fail as a conflict at evaluation. Evaluation, proposal, acceptance, forecast and goal progress SHALL agree on one rate set.

#### Scenario: Inverse-only rate
- **WHEN** only EUR/USD 0.5 exists and a USD allocation is valued in EUR
- **THEN** evaluation converts it with exact inversion and records no conversion gap

#### Scenario: Conflicting same-day pair
- **WHEN** USD/EUR and EUR/USD are not reciprocal and have the same date
- **THEN** evaluation fails with a conflict

### Requirement: Funding backing gaps
A balance or allocation of zero SHALL NOT need a conversion rate and SHALL NOT create a gap. An allocation with money outstanding whose account source is not an eligible unit SHALL create an ineligible-source gap, not a missing-balance gap. A missing anchored balance SHALL stay a missing-balance gap.

#### Scenario: Fully consumed foreign allocation
- **WHEN** an allocation in a currency without a rate has zero outstanding
- **THEN** the run is complete

#### Scenario: Archived source account
- **WHEN** an allocation with money outstanding draws on a unit of an archived account
- **THEN** the run reports an ineligible-source gap for that unit

#### Scenario: Zero balance without a rate
- **WHEN** an eligible unit has an anchored zero balance in a currency without a rate
- **THEN** the run is complete

### Requirement: Proposal order and acceptance
Proposals SHALL be ordered by funding priority descending, then explicit order, then stable identity. A minimum reserve MUST NOT change that order. While a funding shortage exists, a proposal SHALL suggest no money. A proposal MUST NOT suggest money that acceptance of the same run rejects as a funding shortage.

#### Scenario: Priority over reserve
- **WHEN** a priority 0 target has a minimum reserve and a priority 100 target has none
- **THEN** the priority 100 target is funded first

#### Scenario: Source shortage
- **WHEN** an account source is overdrawn by 50 and the pool still has money
- **THEN** a proposal suggests 0 and reports the whole request as shortage

### Requirement: Proposal shortage and estimate
A proposal shortage SHALL be the request minus the amount the capacity can cover, rounded down to the minor unit, with or without partial funding. A request that does not fit and does not allow partial funding SHALL suggest 0. A suggested assignment in another currency than its target SHALL carry a target estimate only when a direct rate exists; otherwise it omits the estimate.

#### Scenario: All-or-nothing shortage
- **WHEN** available cash is 70 and a request for 80 does not allow partial funding
- **THEN** the suggestion is 0 and the shortage is 10

#### Scenario: No estimate rate
- **WHEN** a request is suggested in USD for a EUR target and no USD/EUR rate exists
- **THEN** the proposal carries an assignment without a target estimate

### Requirement: Funding display quantization
Available and unassigned money in a funding run SHALL be rounded down to the minor unit, so the display never exceeds what a proposal or acceptance can assign. Assigned, shortage and deficit keep their stated rounding. Displayed available, assigned and unassigned money can differ from exact arithmetic by less than one minor unit; exact values stay available for shortage and net cash.

#### Scenario: Sub-minor remainder
- **WHEN** exact unassigned money is 10.006 EUR
- **THEN** the displayed unassigned money is 10.00 EUR and an allocation of 10.00 is accepted

### Requirement: Accepted consumption rate date
Accepted conversion of a funding use SHALL select its rate on or before the financial date of the linked actual, not the funding cutoff. A rate dated after that date SHALL NOT convert the use, even when the cutoff is later.

#### Scenario: Future actual with a same-day rate
- **WHEN** a foreign-currency use is linked to an actual dated after the cutoff and its rate has that date
- **THEN** the use converts at that rate

#### Scenario: Rate after the actual
- **WHEN** a use rate is dated after the actual date but before the cutoff
- **THEN** the use fails with a currency mismatch

### Requirement: Goal progress basis
Goal progress SHALL be computed in the target currency when the target has an amount, and in the reporting currency otherwise. Allocations in the target currency SHALL need no rate. Other allocations SHALL convert with the context rates, and each missing rate SHALL be a gap that names its currency pair. An allocation with zero outstanding SHALL be skipped. An absent target amount SHALL be the gap "goal target missing". The context reporting currency SHALL equal the funding reporting currency. A positive funding shortage SHALL add the gap "funding shortage". The retained assignment estimate is evidence only.

#### Scenario: Same-currency goal without a reporting rate
- **WHEN** a 500 USD target has a 300 USD allocation, the reporting currency is EUR and no rate exists
- **THEN** funded is 300 USD, needed is 200 USD and the result has no gap

#### Scenario: Missing allocation rate
- **WHEN** a EUR allocation backs a 500 USD target and no EUR/USD rate exists
- **THEN** the allocation adds nothing to funded and the gap names EUR/USD
- **AND** needed, overfunded and ratio are unavailable

#### Scenario: Zero allocation in another currency
- **WHEN** a fully consumed EUR allocation backs a 500 USD target and no rate exists
- **THEN** progress is complete and the allocation adds no gap

#### Scenario: Goal without a target amount
- **WHEN** the target has no amount
- **THEN** funded is in the reporting currency and the gap is "goal target missing"

#### Scenario: Mismatched reporting currency
- **WHEN** the context reporting currency differs from the funding reporting currency
- **THEN** evaluation fails with an invalid goal funding basis

#### Scenario: Funding shortage
- **WHEN** the funding run has a positive shortage
- **THEN** the result includes the gap "funding shortage"
