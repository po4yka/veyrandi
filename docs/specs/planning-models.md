---
paths:
  - Sources/VeyrandiCore/Domain/Planning
  - Sources/VeyrandiCore/Domain/Evaluation
  - Sources/VeyrandiUI/CommandReview
---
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
The Core SHALL merge accepted future movements, remaining obligations and scenario assumptions in deterministic end-of-day order. Future movements from imported agent history SHALL NOT change forecast balances. Explicit links SHALL replace assumptions by obligations and covered parts by actuals. It SHALL retain source identities, exact values, currency basis and missing coverage. The run MUST NOT change accounting or treat future income as current backing. Missing dates, opening balances or rates SHALL remain gaps. Per-currency output and reporting conversion SHALL require explicit rates.

#### Scenario: Paid stage replacement
- **WHEN** an obligation 900 is covered by an accepted future payment 300 and replaces a planned assumption 900
- **THEN** forecast cash outflow is 900, comprising actual 300 and remaining obligation 600
- **AND** repeated input identities are rejected and input order does not change the result

### Requirement: Received cash funding execution
The Core SHALL net signed eligible received balances before separating available cash and deficit. Credit and investment accounts MUST NOT supply backing. Account assignments and pool assignments SHALL share backing. Outstanding allocations SHALL subtract effective uses once and retain original assigned denomination. Missing backing SHALL block dependent proposals, except that proposals SHALL go ahead under the same missing-rate rule as a new assignment, with the currencies of the requests in place of the assignment currency. Protected release and reassignment SHALL require confirmation. Deterministic proposals SHALL apply priority, explicit order and stable identity, respect minimum reserves, report shortages and support fixed, top-up, recurring and amount-by-date contribution inputs. Daily allowance SHALL include today and expose deficit separately. A new assignment SHALL be accepted when the only gaps are missing rates of currencies other than the assignment currency; money that has no rate MUST NOT add to the available cash, and in each currency with no rate the signed eligible cash SHALL cover the money already assigned in that currency, and each such account SHALL cover the money assigned from it. Every other gap, a move or release of assigned money, and an assignment in the currency with no rate SHALL still be refused.

#### Scenario: Shared backing and shortage
- **WHEN** eligible units hold 100 and -30 and one shared target has an outstanding assignment 50
- **THEN** available cash is 70 and unassigned cash is 20
- **AND** a proposal for 30 reports shortage 10 without changing accepted allocations

#### Scenario: Exact contribution and allowance
- **WHEN** a target needs 100 over three remaining contribution slots
- **THEN** suggestions total 100 using deterministic residual minor-unit allocation
- **AND** zero remaining days makes the allowance unavailable

#### Scenario: Set aside while another currency has no rate
- **WHEN** an envelope or goal in EUR has 500 EUR cash, 300 EUR assigned, and an account of 1000 USD with no USD rate
- **THEN** setting aside 50 EUR is accepted and leaves 150 EUR unassigned
- **AND** setting aside 250 EUR fails as a shortage, and setting aside 10 USD, a release, or a missing balance still fails as incomplete
- **AND** a negative USD balance, USD already assigned beyond the USD cash, or USD assigned from one account beyond its cash or from a credit account still fails as incomplete

#### Scenario: Fund envelopes while another currency has no rate
- **WHEN** the same book asks for proposals of 50 EUR and 250 EUR for two envelopes
- **THEN** the first proposal is 50 EUR and the second is 0 EUR with a shortage of 100 EUR, because only the 200 EUR not set aside counts
- **AND** a proposal in USD, or any proposal while the USD balance is negative, still fails as incomplete
- Test: `FundingAcceptanceOtherCurrencyTests.aProposalCountsOnlyTheBudgetCurrencyWhenAnotherHasNoRate`, `FundingAcceptanceOtherCurrencyTests.aProposalStillNeedsTheRateOfItsOwnCurrencyAndNoDebtWithoutARate`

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

### Requirement: Forecast balance floor path
The forecast balance floor SHALL be one amount in the reporting currency for all money, and it SHALL apply to the reporting path only. A native currency path holds part of the money, so its floor MUST be zero and its floor shortage equals its deficit.

#### Scenario: Floor with two currencies
- **WHEN** the reporting currency is EUR, the floor is 1000 EUR, and the units hold 200 EUR and 5000 USD with a rate
- **THEN** the EUR native path reports no floor shortage and the reporting path compares the converted total with 1000 EUR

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

### Requirement: Funding consumption of a removed or lowered record
A consumption whose record has no financial effect, or whose record amount is below the posted consumption of its uses, SHALL stay stored and MUST NOT count. Its money stays allocated, the record has no actual coverage, and the funding run SHALL name the record as an inactive consumption. An inactive consumption MUST NOT make the run incomplete. Acceptance MUST reject a new consumption of such a record.

#### Scenario: Removed record
- **WHEN** a record with an accepted consumption of 200 from an allocation of 300 is trashed
- **THEN** the allocation holds 300, the run names the record as an inactive consumption, and a restore of the record makes the consumption count again

#### Scenario: Release after removal of a plan payment
- **WHEN** a person removes a payment of 300 from a plan with 400 assigned
- **THEN** the plan and release form both show 400 available for release at the same cutoff
- **AND** if a release needs the inactive use, the ledger retires that use and keeps its history
- **AND** restoring the payment after a full release restores the expense without consuming the money again

#### Scenario: Record corrected below its consumption
- **WHEN** a record with accepted consumptions of 120 and 80 is corrected from 200 to 150
- **THEN** neither consumption counts, the allocation holds its full amount, and the run names the record as an inactive consumption

#### Scenario: New consumption of an inactive record
- **WHEN** a new consumption names a record whose consumption is inactive
- **THEN** acceptance fails and the stored records are unchanged

### Requirement: Funding exchange selection
Funding and forecast conversions SHALL use the dated direct-or-inverse selection of the financial values rules, including its direct quote precedence. An inverse-only rate converts exactly. A direct quote SHALL win over an inverted quote of the same date, even when the two are not reciprocal. A funding or forecast rate set SHALL hold at most one rate for each ordered currency pair, and building a read with a second rate for the same ordered pair MUST fail as a duplicate identity. In a calculation context, which can hold several rates for one pair, quotes of one orientation dated the same day whose rates differ SHALL fail as a conflict at selection. Evaluation, proposal, acceptance, forecast and goal progress SHALL agree on one rate set.

#### Scenario: Inverse-only rate
- **WHEN** only EUR/USD 0.5 exists and a USD allocation is valued in EUR
- **THEN** evaluation converts it with exact inversion and records no conversion gap

#### Scenario: Direct quote and non-reciprocal inverted quote on one day
- **WHEN** USD/EUR 0.9 and EUR/USD 1.2 have the same date, which are not reciprocal, and a USD allocation is valued in EUR
- **THEN** evaluation uses the direct USD/EUR quote and reports no conflict

#### Scenario: Conflicting same-day pair
- **WHEN** a calculation context holds two USD/EUR quotes with different rates and the same date, and goal progress converts between the two currencies
- **THEN** selection fails with a conflict

#### Scenario: Second rate for one ordered pair in a funding read
- **WHEN** a funding read holds two USD/EUR rates
- **THEN** building the read fails as a duplicate identity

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

### Requirement: Explicit bounded recurrence anchor
Every terms entry given to calendar expansion SHALL carry an explicit anchor that is not later than the terms' effective start. Terms of one rule MAY share one anchor, so a new terms record keeps the schedule phase. A schedule interval MUST NOT exceed the representable financial span, rounded up to whole units: 3,652,059 days, 521,723 weeks, 119,988 months or 9,999 years. Schedule creation MUST reject a larger interval, so expansion never fails on a seek overflow.

#### Scenario: Phase kept across a terms revision
- **WHEN** an interval of 10 days is anchored on 2024-01-01 in terms A that end on 2024-01-31 and in terms B that start on 2024-02-01 with the same anchor
- **THEN** the slots are 2024-01-01, 01-11, 01-21, 01-31, 02-10 and 02-20

#### Scenario: Anchor after the effective start
- **WHEN** a terms entry has anchor 2024-02-01 and effective start 2024-01-01
- **THEN** expansion fails with an out-of-range error for the anchor

#### Scenario: Interval beyond the day span
- **WHEN** a monthly schedule is created with an interval of 119,989 months
- **THEN** creation fails with an out-of-range error
- **AND** an interval of 119,988 months is accepted and produces no slot after its anchor in the window

#### Scenario: Window before the anchor phase
- **WHEN** a monthly schedule with an interval of 3 months is anchored on 2024-01-15 and the window starts on 2024-05-01
- **THEN** the first slot is 2024-07-15

### Requirement: Calendar lifecycle effect
Calendar expansion SHALL use one financial-effect predicate. An archived rule, archived terms and an archived occurrence MUST keep their financial effect and generate or annotate slots. A trashed rule or trashed terms SHALL generate no slot. A trashed occurrence MUST NOT annotate a slot, MUST NOT count as a processed slot and MUST NOT reserve its economic slot. Preparation MUST reject a slot whose recorded occurrence has no financial effect, whatever its outcome.

#### Scenario: Archived terms keep their slots
- **WHEN** a rule has archived terms for January and active terms for February
- **THEN** expansion over both months returns the January and February slots

#### Scenario: Trashed skipped occurrence
- **WHEN** an occurrence with outcome skipped is trashed
- **THEN** its slot is planned and not existing
- **AND** preparing that slot fails with an invalid-state error

#### Scenario: Archived occurrence
- **WHEN** a prepared occurrence is archived
- **THEN** its slot is existing with the prepared outcome and preparation returns the existing occurrence

### Requirement: Retained occurrences stay visible
Expansion SHALL return a recorded occurrence that has financial effect and a processed outcome as an existing slot when the current terms no longer generate its nominal slot and the slot lies in the window. The slot SHALL keep the recorded key and use the nominal slot as its due date, with no instant. A pending or failed occurrence whose slot is no longer generated SHALL be dropped. Such slots count toward the slot limit.

#### Scenario: Retroactive terms change
- **WHEN** an occurrence for 2024-01-31 has outcome prepared and a retroactive terms edit moves the monthly day to 15
- **THEN** expansion over January returns the slot 2024-01-15 as planned and the slot 2024-01-31 as existing with the prepared outcome

#### Scenario: Stale pending occurrence
- **WHEN** a pending occurrence slot is no longer generated
- **THEN** expansion returns no slot for it

### Requirement: Terms-independent slot identity
An occurrence key SHALL identify its rule, the terms record that generated it and the nominal slot. Two non-overlapping terms records MAY have the same edit revision. Overrides and existing occurrences SHALL match a slot by its rule and nominal slot, not by the terms in their key. An override whose terms record is superseded SHALL apply to the same nominal slot. Expansion MUST fail with an invalid-value error when an override names a nominal slot that no effective terms of the rule generate. Overrides for one nominal slot MUST be unique. A skipped override MUST NOT carry a due date or an amount.

#### Scenario: Terms with equal revisions
- **WHEN** a rule has two non-overlapping terms records that both have revision 0
- **THEN** expansion returns the slots of both records and each slot key names its own terms record

#### Scenario: Override survives a terms edit
- **WHEN** a skip override was made against terms A and the schedule now comes from terms B for the same nominal slot
- **THEN** that slot is skipped

#### Scenario: Override for a slot the schedule never generates
- **WHEN** a monthly day 31 schedule with the skip policy has an override for 2024-04-30
- **THEN** expansion fails with an invalid-value error for the override nominal slot

#### Scenario: Contradictory skipped override
- **WHEN** an override is skipped and also has a due date
- **THEN** expansion fails with an invalid-value error

### Requirement: Proleptic local schedule instants
A timed slot SHALL resolve its instant from the proleptic Gregorian financial day and the stored zone's offset, with no Julian cutover. An offset with seconds MUST resolve without failure. A repeated local time SHALL use the earlier instant, and a missing local time or a missing whole day SHALL use the first instant after the gap, both with their adjustment. Expansion SHALL resolve an instant only for planned, pending and failed slots. A paused, skipped or processed slot SHALL have no instant and no adjustment, and a clock failure for it MUST NOT abort the expansion.

#### Scenario: Day before the Gregorian cutover
- **WHEN** a UTC schedule at 09:00 expands the day 1582-10-10
- **THEN** the due date is 1582-10-10 and the instant is -12219692400 seconds from 1970-01-01T00:00:00Z with adjustment none

#### Scenario: Sub-minute historical offset
- **WHEN** the zone Africa/Monrovia at 02:30 expands 1950-03-15
- **THEN** the instant is -624833130 seconds with adjustment none

#### Scenario: Paused slot
- **WHEN** a slot is paused
- **THEN** it has no instant and adjustment none

### Requirement: Explicit preparation history and revisions
Due preparation SHALL require the caller to pass the existing occurrence list. The request SHALL carry the expected revision of the previous occurrence separately from the metadata of the new obligation and draft. New records MUST start at the initial revision. A previous occurrence MUST match the expected revision, or preparation fails with a conflict. A request update time earlier than the previous occurrence's update time MUST fail with a conflict. The prepared occurrence SHALL advance the previous revision and keep its creation time.

#### Scenario: Retry of a failed occurrence at a later revision
- **WHEN** a failed occurrence has revision 3 and a retry request has expected occurrence revision 3 and new-record metadata at the initial revision
- **THEN** preparation returns an occurrence at revision 4 with a new obligation and draft at the initial revision

#### Scenario: Stale expected revision
- **WHEN** the expected occurrence revision is 2 and the previous occurrence has revision 3
- **THEN** preparation fails with a conflict

#### Scenario: Update time before the previous update
- **WHEN** the request update time is earlier than the previous occurrence's update time
- **THEN** preparation fails with a conflict and not with a timestamp error

### Requirement: Calendar status uses current coverage and bounded dispute
Status SHALL count only effective coverage whose actual component dates are on or before the cutoff as paid. Coverage that a later record change leaves above the actual limit is inactive, as the requirement "Obligation coverage of a removed or lowered record" states. An effective coverage whose actual date is missing MUST fail with a missing-reference error. A dispute SHALL be non-negative, in the obligation currency and not larger than the standing claim, which is due minus waived minus cancelled. A dispute is separate from settlement, so a paid or settled obligation MAY carry a dispute.

#### Scenario: Future payment
- **WHEN** an obligation 100 due on 2024-01-01 has coverage 100 whose actual is dated 2024-01-10 and the cutoff is 2024-01-05
- **THEN** paid is 0, remaining is 100 and the status is unpaid

#### Scenario: Dispute on a part-paid obligation
- **WHEN** an obligation 100 has paid 60 and a recorded dispute of 50
- **THEN** status reports remaining 40, disputed 50 and status partial

#### Scenario: Dispute above the standing claim
- **WHEN** an obligation 100 has waived 20 and a dispute of 81
- **THEN** status fails with an out-of-range error

### Requirement: Disputed totals by direction
A calendar day total SHALL report disputed payable and disputed receivable amounts as separate figures per currency. It MUST NOT combine opposite directions.

#### Scenario: Both directions disputed
- **WHEN** one day has a payable item with dispute 30 and a receivable item with dispute 10 in one currency
- **THEN** the total reports disputed payable 30 and disputed receivable 10

### Requirement: Deterministic actual coverage validation
Actual-coverage validation SHALL examine components in a stable order by space and component identifier, so the same invalid input always reports the same error. It SHALL group effective coverage by actual component once. It MUST ignore coverage without financial effect, including coverage whose actual component is absent. Effective coverage of an absent component MUST fail with a missing-reference error.

#### Scenario: Several violations
- **WHEN** two components both exceed their limits in different ways
- **THEN** the reported error is the one for the component with the lower identifier on every run

#### Scenario: Trashed coverage with an absent component
- **WHEN** trashed coverage names an actual component that is not available
- **THEN** validation passes

### Requirement: Single conversion path for coverage
Coverage amounts SHALL be accepted only when the actual money converted with the stated rate and quantized half-even to the obligation currency's minor units equals the obligation money. Conversion SHALL use exact rational arithmetic, so a product wider than 38 significant digits is not rejected. Coverage in one currency MUST NOT carry a rate and MUST have equal amounts.

#### Scenario: Wide product
- **WHEN** actual USD 12345678901234567890.12 converts at 1.234567890123456789012 to EUR 15241578753238836750.49
- **THEN** the coverage amounts are accepted

#### Scenario: Same currency with a rate
- **WHEN** coverage in one currency carries any exchange rate
- **THEN** creation fails with an invalid-value error for same-currency coverage

### Requirement: Planning capture of ledger movements
Planning engine input capture for a ledger SHALL record each account movement with its revision and amount, as the common ledger capture does.

#### Scenario: Movement edit changes the captured inputs
- **WHEN** a subscription discovery runs over a ledger whose movement amount differs by one minor unit but whose event revision is equal
- **THEN** the captured input values differ

### Requirement: Budget spending inputs
A missing-date gap SHALL be raised only for an event that holds a consumption component and passes the cutoff check. Income and transfer events without the selected date MUST NOT make a period unknown. Tag and context rules SHALL match through tag links targeting an event, a component or a split, and through effective context links targeting an event. An unsplit component SHALL match a rule through its event or component links. A trashed context link MUST NOT match. A context link with an apportioned share SHALL raise a gap and MUST NOT be counted as a full match. A tag link or context link that targets an event, component or split missing from the ledger MUST be rejected. An unclassified refund that is not selected while an active inclusion rule is restricted by category SHALL raise a gap.

#### Scenario: Income without the bank date
- **WHEN** a budget uses the bank booking date and an income event has no booking date, next to an expense of 30 that has one
- **THEN** spending is 30, remaining is known and no missing-date gap is raised

#### Scenario: Expense without the bank date
- **WHEN** an expense has no booking date under the bank booking basis
- **THEN** every period lists a missing-date gap that names the event and the period, and its remaining and ratio are unknown

#### Scenario: Tag on an unsplit component
- **WHEN** a tag link targets an unsplit expense component and a rule includes that tag
- **THEN** the expense is counted
- **AND** the same expense is not counted for a rule that includes another tag

#### Scenario: Context on an event
- **WHEN** a context link with full reference targets an event and a rule includes that context
- **THEN** the event components are counted; a trashed link leaves them out

#### Scenario: Link to a missing target
- **WHEN** a tag link targets a component id that is not in the ledger
- **THEN** evaluation fails with a missing reference

#### Scenario: Unclassified refund
- **WHEN** an expense 100 in category Food and a refund 20 without classification meet an include rule for Food
- **THEN** spending is 100 and the period lists an "unclassified refund" gap

### Requirement: Budget gap attribution
Every budget gap text SHALL end with the id of the period it concerns. Each budget period result SHALL list its own gaps and expose completeness. The result gap list SHALL be the ordered union of all period gaps. A period with an unconverted expense MUST report itself incomplete, and a period without a gap MUST report complete. A repeated gap in one period SHALL appear once.

#### Scenario: One period lacks a rate
- **WHEN** an expense of 10 EUR without a rate falls in the first of two periods
- **THEN** the first period lists a "budget FX EUR" gap ending with its id and reports incomplete
- **AND** the second period lists no gap and reports complete

### Requirement: Trashed budget periods have no effect
Overlap validation of budget periods SHALL consider only periods that have financial effect. Identity, space, budget and currency checks SHALL still apply to every supplied period. A trashed period MUST NOT make evaluation fail and MUST NOT appear in the result.

#### Scenario: Trashed period overlaps its replacement
- **WHEN** a trashed period 1 to 10 and an active period 5 to 14 are supplied for one budget
- **THEN** evaluation returns one result for the active period

#### Scenario: Active periods overlap
- **WHEN** two active periods overlap
- **THEN** evaluation fails as an invalid value

### Requirement: Budget mode inputs
An expense-limit budget MUST NOT accept cash funding. A cash-assignment budget MUST NOT accept a period limit or a rollover other than none. A mismatched input SHALL be rejected as an invalid value, not ignored. In cash-assignment mode a period carry SHALL be zero.

#### Scenario: Limit in cash mode
- **WHEN** a cash-assignment period has a limit 100
- **THEN** evaluation fails as an invalid value

#### Scenario: Funding in expense mode
- **WHEN** cash funding is supplied for a period of an expense-limit budget
- **THEN** evaluation fails as an invalid value

#### Scenario: Rollover in cash mode
- **WHEN** a cash-assignment period asks for signed rollover
- **THEN** evaluation fails as an invalid value

### Requirement: Budget closed basis linkage
A closed basis SHALL be accepted only for a period that has a closed snapshot reference. A period with a closed snapshot and no closed basis SHALL list a gap and expose no closed spending or divergence. A closed basis for a period without a snapshot reference MUST be rejected.

#### Scenario: Snapshot without basis
- **WHEN** a period has a closed snapshot and the retained basis has no entry for it
- **THEN** the period lists a "budget closed basis missing" gap and its closed spending is unknown

#### Scenario: Basis without snapshot
- **WHEN** a retained closed basis names a period without a closed snapshot
- **THEN** evaluation fails as an invalid value

### Requirement: Cash assignment funding attribution
An allocation of the budget target SHALL count for a cash-assignment period when its period lies inside the budget period dates, or when it has no period and the budget period contains the cutoff. An allocation whose period does not overlap the budget period MUST be ignored. An allocation whose period overlaps but is not contained in the budget period, and a period-less allocation for a period that does not contain the cutoff, SHALL raise a "budget funding period" gap and make capacity unknown. A reassignment of allocated money to a debt-repayment target SHALL stay in the capacity, so spending and capacity count a card purchase once. Remaining SHALL still subtract the reassigned amount. A funding gap that does not concern the target allocations, such as a missing balance of an unrelated account unit, MUST NOT block the budget. A missing outstanding entry SHALL raise its own "budget funding outstanding" gap.

#### Scenario: Allocation spans two periods
- **WHEN** an allocation of 100 is dated 1 to 20 and the budget periods are 1 to 10 and 11 to 20
- **THEN** both periods list a "budget funding period" gap and report no capacity

#### Scenario: Allocation inside the period
- **WHEN** an allocation of 100 is dated 3 to 5 and the budget period is 1 to 10
- **THEN** capacity is 100

#### Scenario: Allocation outside the period
- **WHEN** an allocation is dated 11 to 20 and the budget period is 1 to 10
- **THEN** the allocation adds nothing and no funding-period gap is raised

#### Scenario: Card purchase reassigned to the reserve
- **WHEN** an allocation of 100 reassigns 40 to a debt-repayment target for a card purchase of 40 counted as spending
- **THEN** capacity is 100, spending is 40, remaining is 60 and the ratio is 40 over 100

#### Scenario: Unrelated balance gap
- **WHEN** another account unit has no anchored balance and the target allocations are sourced elsewhere
- **THEN** capacity and remaining are still known

### Requirement: Rollover from unfinished periods
Carry that comes from a period whose end is after the cutoff SHALL be provisional. The receiving period SHALL list a "budget carry provisional" gap that names the period the carry comes from, and the provisional state SHALL pass on to every later period that receives carry derived from it. The carry value SHALL still apply to capacity. A period that ended on or before the cutoff MUST NOT produce provisional carry. Rollover mode none MUST NOT produce provisional carry.

#### Scenario: Carry from the current period
- **WHEN** a period of days 1 to 10 under positive-only rollover has remaining 40 at cutoff day 3, and the next period starts at day 11
- **THEN** the next period capacity includes the carry 40 and lists a "budget carry provisional" gap that names the first period as the source

#### Scenario: Chain of unfinished periods
- **WHEN** three periods all end after the cutoff and each carries to the next
- **THEN** the second period names the first as the source and the third period names the second, so the two gap texts differ

#### Scenario: Carry from an ended period
- **WHEN** the cutoff is day 10 or later
- **THEN** the next period lists no provisional carry gap

### Requirement: Threshold against exhausted capacity
A period SHALL expose capacity exhaustion when the stated capacity is positive, the effective capacity after carry is not positive, the spending is known and spending is positive. A threshold check on an exhausted period SHALL report that the threshold is reached. The ratio SHALL stay unknown in that case, and a zero stated capacity MUST stay unavailable.

#### Scenario: Deficit carry removes the capacity
- **WHEN** the limit is 100, the signed carry is -150 and spending is 30
- **THEN** the ratio is unknown and any non-negative threshold is reached

#### Scenario: Zero stated capacity
- **WHEN** the limit is 0 and spending is 30
- **THEN** the threshold check is unavailable

### Requirement: Budget period expansion at calendar limits
Budget period expansion SHALL return every period that intersects the window, including a final period whose next boundary lies after the last supported date. The end of such a period SHALL be 9999-12-31, and no later period SHALL be produced. An anchor at the first supported date SHALL expand normally.

#### Scenario: Window in the last supported month
- **WHEN** a monthly cycle anchored at 2026-01-01 is expanded for 9999-12-01 to 9999-12-31
- **THEN** one period 9999-12-01 to 9999-12-31 is returned

#### Scenario: Cycle larger than the calendar
- **WHEN** a cycle of 9000 years anchored at 2026-01-01 is expanded for 2026-01-01 to 2030-01-01
- **THEN** one period 2026-01-01 to 9999-12-31 is returned

### Requirement: Budget input capture
The calculation context of a budget result SHALL capture every input that changes the result: the date basis, the category descendant flag, tag links, context links, closed bases and the cash funding target of each period. Two evaluations that differ in one of these inputs MUST NOT share the same captured inputs.

#### Scenario: Different tag links
- **WHEN** the same budget is evaluated with two different tag link sets
- **THEN** the captured inputs of the two results differ

#### Scenario: Different closed basis
- **WHEN** the same period is evaluated with closed bases 110 and 120
- **THEN** the captured inputs of the two results differ

### Requirement: Card reserve read lifecycle
Card reserve validation SHALL apply binding and link uniqueness and binding resolution only to records that have financial effect. A trashed binding or link MUST NOT make other cards fail and MUST NOT block a new binding of the same card or target. Space scope SHALL still be checked for trashed records. Validation of an existing link SHALL NOT reject an actual dated after the read cutoff. A new request SHALL still require its actual to be dated on or before the cutoff.

#### Scenario: Trashed binding of another card
- **WHEN** one binding is trashed and a second card has an effective binding
- **THEN** accepting a request for the second card succeeds

#### Scenario: Rebinding after trash
- **WHEN** a trashed binding exists for a card and a new binding for the same card is supplied
- **THEN** validation passes

#### Scenario: Link dated after the cutoff
- **WHEN** an existing link points to an actual dated after the read cutoff
- **THEN** the summary succeeds
- **AND** a new request for that actual fails with a missing reference

### Requirement: Card purchase source
The source allocation of a card purchase reassignment MUST NOT target a debt-repayment target. A read whose existing purchase link has such a source SHALL be rejected as a conflict.

#### Scenario: Another card's reserve as source
- **WHEN** a purchase request names an allocation of a second card's repayment reserve
- **THEN** acceptance fails as an invalid value

### Requirement: Card actual joint cap
A card purchase reserve and direct consumed funding of the same actual component MUST NOT together exceed the component amount.

#### Scenario: Reserve plus consumption
- **WHEN** a card purchase of 40 has a consumed funding use of 30 and a reserve request of 20 is made
- **THEN** acceptance fails with an out-of-range coverage error
- **AND** a reserve request of 10 is accepted

### Requirement: Card payment credited part
A same-currency card payment SHALL take the credit to the card from the requested component. A credit that belongs to another principal component of the event MUST be rejected. A foreign-currency payment SHALL be accepted only when the event holds exactly one outgoing principal component, so the credited part is unambiguous.

#### Scenario: Two payments in one event
- **WHEN** one event pays card 1 and card 2 with equal amounts in separate principal components and the request uses the card 1 payment with the card 2 binding
- **THEN** acceptance fails as an invalid value

#### Scenario: Ambiguous foreign payments
- **WHEN** an event holds two outgoing principal components that convert to the same card credit
- **THEN** acceptance of a foreign payment fails as an invalid value

### Requirement: Card reserve summary
The card summary SHALL convert the reserve of the card target with the read's reporting rates. An allocation that cannot be converted SHALL be listed as a "card-reserve-rate" gap, and unreserved debt SHALL then be unknown. The summary MUST NOT throw for an unconvertible allocation. A zero card debt SHALL give an exact zero unreserved debt without a rate. The summary field for the funding shortage SHALL be named as the shortage of the whole funding read. Funding gaps SHALL use stable codes "funding-balance" and "funding-conversion" in sorted order.

#### Scenario: Estimate rate and reporting currency differ
- **WHEN** a 40 EUR allocation has an EUR to GBP estimate rate and the reporting currency is USD with an EUR to USD rate
- **THEN** the reserve is the USD value of 40 EUR

#### Scenario: No rate for the allocation
- **WHEN** a 40 EUR allocation has no rate to the reporting currency
- **THEN** the summary lists a "card-reserve-rate" gap and its unreserved debt is unknown

#### Scenario: Zero foreign debt
- **WHEN** the card balance is 0 EUR and no EUR rate exists
- **THEN** unreserved debt is an exact zero in the reporting currency and no "card-debt-rate" gap is listed

### Requirement: Card funding capture
The captured context of a card read SHALL include the target and period of each allocation, the kind and allocation of each funding use, and each consumption conversion, as named values. It SHALL capture all input records of the read, the events included, in one pass, with one input for each record in the canonical order of the context.

#### Scenario: Different use kind
- **WHEN** two reads hold uses with equal ids, revisions and amounts but different kinds
- **THEN** their captured contexts differ

#### Scenario: Card with two thousand links
- **WHEN** a card has 2000 purchase links of 0.01 USD, each on its own purchase of 1 USD, and one more purchase link of 0.01 USD is accepted
- **THEN** the read has 2001 links
- **AND** the card summary has a reserve of 20.01 USD, a debt of 40 USD, an unreserved debt of 19.99 USD, no funding shortage and no gaps
- **AND** its context has 12014 inputs, one for each captured record, in the canonical order of the context

### Requirement: Cost pricing consistency
A cost pricing value SHALL NOT hold a quantity without a unit price and SHALL NOT hold a unit price together with a non-empty estimate range. A unit price without a quantity SHALL mean quantity one. The unit price path SHALL give equal low, target and high values of quantity times unit price.

#### Scenario: Quantity without a price
- **WHEN** a pricing value has quantity 3 and no unit price
- **THEN** creation fails as an invalid value

#### Scenario: Price and estimate together
- **WHEN** a pricing value has a unit price 10 and an estimate target 12
- **THEN** creation fails as an invalid value

#### Scenario: Unit price total
- **WHEN** a component has quantity 3 and unit price 10
- **THEN** its low, target and high values are all 30

### Requirement: Cost hierarchy lifecycle
Cost hierarchy validation SHALL start chains only from components that have financial effect. A trashed component MUST NOT make validation fail, including when its parent is not supplied. Cycles, missing parents of effective components and variant or space mismatches SHALL still fail. Validation SHALL visit each component once.

#### Scenario: Trashed component with a missing parent
- **WHEN** a trashed component names a parent that is not supplied
- **THEN** hierarchy validation passes

#### Scenario: Effective component with a missing parent
- **WHEN** an effective component names a parent that is not supplied
- **THEN** hierarchy validation fails with a missing reference

#### Scenario: Long chain
- **WHEN** 10000 components form one linear chain
- **THEN** validation passes

### Requirement: Deposit settlement evidence at the minor unit
Plan actual evaluation SHALL sum the exact converted native settlement shares of one deposit exposure and settlement kind, quantize that sum once to the minor units of the exposure currency with half-even rounding, and compare the result with the declared returned or retained amount. It MUST NOT compare an unrounded rational with a decimal amount. The quantized total SHALL be the native settled amount used for exposure.

#### Scenario: Non-terminating inverse conversion
- **WHEN** a deposit of 100 USD receives a return of 100 EUR with accepted evidence of 3 EUR per USD and declares returned 33.33 USD
- **THEN** the native settlement is 33.33 USD after one half-even quantization of 33.333... USD
- **AND** evaluation does not throw and refundable exposure is 66.67 USD

#### Scenario: Declared amount differs from the quantized total
- **WHEN** the same return declares returned 33.34 USD
- **THEN** evaluation rejects the deposit settlement evidence with an invalid-value error

### Requirement: Deposit validation carries no dated gaps
The undated consistency check of deposit settlement evidence MUST NOT append a conversion gap. A settlement conversion gap SHALL arise only in the as-of projection, for a settlement that is dated on or before the cutoff and belongs to an exposure of a selected cost. A settlement without accepted conversion evidence SHALL skip the declared-amount comparison until that evidence exists.

#### Scenario: Future or unselected foreign settlement
- **WHEN** a foreign settlement without accepted conversion evidence is dated after the cutoff, or belongs to a deposit cost outside the selected estimate
- **THEN** evaluation adds no settlement conversion gap
- **AND** variance and unpaid cash stay available when nothing else is missing

#### Scenario: Current settlement of a selected cost
- **WHEN** a foreign settlement on or before the cutoff of a selected deposit cost has no accepted conversion evidence
- **THEN** evaluation adds one conversion gap for that settlement and variance and unpaid cash are unavailable

### Requirement: Trashed deposit settlement has no financial effect
A deposit settlement without financial effect SHALL need only a matching space. Evaluation MUST NOT require its exposure record, its settled ledger component or its classification to be present or effective.

#### Scenario: Trashed settlement with a trashed return event
- **WHEN** a deposit settlement and its returned ledger event are both trashed
- **THEN** evaluation succeeds and the settlement changes no total

### Requirement: Deposit purposes pair with deposit costs
A plan actual link whose actual purpose is deposit exposure, deposit return or retained deposit SHALL reference a cost of kind deposit. A deposit exposure SHALL reference an active cost of kind deposit that exists in the supplied costs. An active deposit return or retained deposit link on a cost without an active exposure MUST add a gap and MUST NOT silently change refunds or consumption.

#### Scenario: Deposit payment on an item cost
- **WHEN** a deposit exposure actual is linked to a cost of kind item
- **THEN** evaluation rejects the link with an invalid-value error

#### Scenario: Retained deposit without exposure
- **WHEN** a retained deposit actual is linked to a deposit cost that has no active exposure
- **THEN** evaluation adds a gap that names the link and variance and unpaid cash are unavailable

### Requirement: Deposit exposure amount currency
A deposit exposure amount set SHALL reject a disputed amount in another currency than the paid amount with a currency-mismatch error. It SHALL use an out-of-range error only for a negative outstanding amount or a disputed amount above the outstanding amount.

#### Scenario: Disputed amount in another currency
- **WHEN** a deposit exposure of 100 USD declares a disputed amount of 10 EUR
- **THEN** creation fails with a currency-mismatch error

### Requirement: Settlement-backed deposit valuation
Refund and consumption values of deposit return and retained deposit links on a cost with an active exposure SHALL come from the accepted native settlement converted once to the reporting currency. They MUST NOT use the reporting rate of the cutoff for the linked share. Refunded, net cash paid and refundable exposure SHALL reconcile for such a cost.

#### Scenario: Return after a market rate change
- **WHEN** a deposit of 300 USD is paid, 200 EUR is returned with accepted conversion 0.5 USD per EUR, and the reporting rate is 2 USD per EUR
- **THEN** refunded is 100 USD, net cash paid is 200 USD and refundable exposure is 200 USD

### Requirement: Refund within its paid allocation
Plan actual evaluation SHALL compare, for each cost, the converted shares of active refund links with the converted shares of active expense and fee links up to the cutoff. A refund total above the paid total MUST add a gap that names the cost. The result SHALL NOT clamp the negative consumed amount, and variance and unpaid cash SHALL be unavailable.

#### Scenario: Refund without a payment
- **WHEN** a refund of 50 is linked to a cost that has no linked payment
- **THEN** evaluation adds a refund-exceeds-paid gap for that cost
- **AND** variance and unpaid cash are unavailable

#### Scenario: Refund within the payment
- **WHEN** a refund of 20 is linked to a cost with a linked payment of 100
- **THEN** evaluation adds no refund gap and consumed is 80

### Requirement: Plan commitment ownership
A plan commitment SHALL carry its `Obligation` record together with its calendar item. The plan of a commitment SHALL be the plan named by the obligation owner. Evaluation MUST throw a missing-reference error when the owner is not a plan of the estimate, MUST NOT default to the root plan, and SHALL capture the obligation record as a read input. The calendar item MUST reference the same obligation.

#### Scenario: Commitment of a cancelled child
- **WHEN** a payable commitment of 40 belongs to a cancelled child plan
- **THEN** it counts as a cancelled-plan commitment and unpaid cash includes it once

#### Scenario: Commitment of a trashed obligation
- **WHEN** the obligation of a payable commitment has no financial effect
- **THEN** the commitment adds nothing to the payable total or to unpaid cash, and its item does not settle a payment stage

#### Scenario: Commitment without a plan owner
- **WHEN** a payable commitment has an independent obligation owner
- **THEN** evaluation throws a missing-reference error

### Requirement: Commitment totals names
The plan actual result SHALL expose the total of all payable commitments as payable commitments and the total of payable commitments of cancelled plans as surviving commitments.

#### Scenario: Active and cancelled commitments
- **WHEN** an active plan has a payable commitment 100 and a cancelled child plan has a payable commitment 40
- **THEN** payable commitments are 140 and surviving commitments are 40

### Requirement: Plan actuals outside the selected estimate
Plan actual evaluation MUST reject an active link to a cost without financial effect with an invalid-state error. An active link to a cost that is not a component of the selected estimate SHALL add a gap that names the link, and variance and unpaid cash SHALL be unavailable.

#### Scenario: Link to a trashed cost
- **WHEN** an active link references a trashed cost
- **THEN** evaluation throws an invalid-state error

#### Scenario: Link to an unselected variant
- **WHEN** an active link references a cost of an unselected variant
- **THEN** the link adds nothing to the totals and evaluation adds a gap that names the link

### Requirement: Obligation coverage of a removed or lowered record
In a calendar status, effective coverage whose record has no financial effect, or whose record amount is below the total of its effective coverage, SHALL stay stored, SHALL pay nothing, and SHALL be named in the inactive coverage of its obligation. The caller states the removed records with the actuals. Coverage of a record that does not exist MUST fail with a missing-reference error, and acceptance of new coverage MUST still refuse both cases.

#### Scenario: Coverage of a trashed record
- **WHEN** an obligation of 100 has coverage of 30 and 40 and the record of the 40 is trashed
- **THEN** paid is 30, the status is partial, and the item names the coverage of 40 as inactive

#### Scenario: Record corrected below its coverage
- **WHEN** a record with coverage of 60 is corrected to 50
- **THEN** the status does not fail, paid is zero, and the item names that coverage as inactive

### Requirement: Plan links to a removed or lowered record
An active plan link whose record has no financial effect, or whose record amount is below the total of its active links, SHALL stay stored, SHALL add nothing to the totals, and SHALL add a gap that names the link. Variance and unpaid cash SHALL be unavailable. A link to a record that does not exist MUST be rejected with a missing-reference error.

#### Scenario: Link to a trashed record
- **WHEN** an active link of 30 references a record that is trashed
- **THEN** gross paid excludes the 30, evaluation does not throw, and a gap names the link

#### Scenario: Record corrected below its links
- **WHEN** links of 40 and 30 reference one record that is corrected to 60
- **THEN** neither link adds to the totals and a gap names each link

### Requirement: Trashed plan has no actual result
When the estimate has no value because the root plan is trashed, plan actual evaluation SHALL return no value with the gaps of the estimate after it validates the supplied links. It MUST NOT throw because the plan has payable commitments.

#### Scenario: Trashed plan with a commitment
- **WHEN** the root plan is trashed and a payable commitment is supplied
- **THEN** the result has no value and carries the inactive plan gap

### Requirement: Deterministic planning validation
When several defects exist in one plan actual, deposit or subscription input, validation SHALL report the defect of the group with the smallest identifier raw value, whatever the input order.

#### Scenario: Two defective actuals
- **WHEN** actual A with the smaller identifier exceeds its cap and actual B with the larger identifier is missing
- **THEN** evaluation throws the out-of-range cap error of A for every input order

### Requirement: Bounded plan input size
Plan actual and plan completion evaluation SHALL reject an input with more than 10,000 records in any one supplied collection with an out-of-range error, before they look up records. They SHALL resolve links, settlements, exposures, fulfilments and owners through keyed indexes and not by scanning a collection per record.

#### Scenario: Oversized link list
- **WHEN** a plan actual input has 10,001 links
- **THEN** evaluation throws an out-of-range error for the calculation size

#### Scenario: Input at the limit
- **WHEN** a plan completion input has exactly 10,000 costs
- **THEN** evaluation completes

### Requirement: Start a plan from a template
Both template selectors SHALL create a fresh plan with the template kind, renewed cost identities and all template fields.

#### Scenario: Replace a priced template
- **WHEN** the person switches from a priced template to one without an estimate
- **THEN** the earlier estimate and all unrelated fields clear
- **AND** a purchase with only a delivery fee uses the fee currency

### Requirement: Plan currency selection
A currency change SHALL clear the affected price, fees, estimate range or stage amount before further input.

#### Scenario: Currency change after price entry
- **WHEN** a person changes a purchase from EUR to JPY after entering a price and fees
- **THEN** both fields are empty and switching back to EUR keeps them empty

### Requirement: Undo a saved plan
The editor SHALL only undo the exact saved plan on the same ledger read basis.

#### Scenario: A later payment or reserve
- **WHEN** a person links a payment after an edit or assigns money after creation
- **THEN** the earlier Undo action is unavailable and a stale request changes nothing

### Requirement: Plan completion selection and lifecycle
Plan completion SHALL take the selected variant identifiers. It MUST ignore required costs of unselected variants. It MUST ignore milestones without financial effect, so a trashed required milestone does not block completion. A selected variant without financial effect SHALL be rejected with an invalid-state error after the trashed-plan check.

#### Scenario: Required cost of an unselected alternative
- **WHEN** a required cost belongs to an alternative variant that is not selected
- **THEN** it is not in the missing fulfilment set and completion is not blocked by it

#### Scenario: Trashed required milestone
- **WHEN** a required milestone with status pending is trashed
- **THEN** it is not in the missing milestone set

#### Scenario: Trashed selected variant
- **WHEN** an effective plan lists a trashed variant as selected
- **THEN** plan completion throws an invalid-state error, as plan cost evaluation does

### Requirement: Completion retained evidence
Plan completion SHALL capture the supplied obligation records and SHALL return the optional stage set and the required milestone set that decided the outcome.

#### Scenario: Decision sets on the result
- **WHEN** a stage is marked optional and a milestone is required
- **THEN** the calculation lists that stage as optional and that milestone as required
- **AND** the result context captures the obligation of the stage

### Requirement: Plan comparison basis alignment
A plan cost calculation SHALL retain the horizon of its input. Plan comparison SHALL take one basis and MUST reject a left or right side whose retained horizon is absent or differs from the basis horizon with an invalid-value error. A comparison basis MUST NOT have an empty included cost set. A comparison SHALL report only the gaps whose cost kind is included, together with the gaps that belong to no cost.

#### Scenario: Different horizons
- **WHEN** two calculations retain different horizons and are compared with one basis
- **THEN** comparison throws an invalid-value error for the incompatible comparison

#### Scenario: Empty cost scope
- **WHEN** a comparison basis is created with no included cost kind
- **THEN** creation fails with an invalid-value error

#### Scenario: Gap of an excluded kind
- **WHEN** one side has an unpriced fee and the basis includes only items
- **THEN** the comparison carries no fee gap and is complete

### Requirement: Empty plan selection is unknown
A plan cost evaluation with an effective plan and no selected variant SHALL return no value and a gap that names the empty selection. A selected variant without components SHALL remain a known zero. The inactive-plan result SHALL be returned before the selected variant lifecycle check, and a selected variant without financial effect of an effective plan SHALL be rejected with an invalid-state error.

#### Scenario: Candidates without a selection
- **WHEN** a plan has two candidate variants and none is selected
- **THEN** the estimate has no value and a no-selected-variant gap

#### Scenario: Trashed plan keeps a selected variant
- **WHEN** a trashed plan still lists its trashed variant as selected
- **THEN** evaluation returns the inactive plan result without throwing

### Requirement: Unavailable tax base is a gap
A tax basis SHALL reference components that exist in the supplied components, or evaluation MUST throw a missing-reference error. A basis component that is trashed, in an unselected variant, or dropped for a missing included parent SHALL make the tax range unknown and add a gap that names the tax cost. Evaluation MUST throw the dependency error only for a cycle.

#### Scenario: Tax base with a trashed parent
- **WHEN** a tax basis lists an included child whose parent is trashed
- **THEN** the tax range is unknown, a gap names the tax and evaluation does not throw

#### Scenario: Tax base in an unselected variant
- **WHEN** a tax basis lists a component of an unselected variant
- **THEN** the tax range is unknown and a gap names the tax

### Requirement: Trashed descendant plan components have no effect
Components owned by a descendant plan without financial effect SHALL add nothing to cash, consumed, refundable or intent totals. A descendant plan that is cancelled and has financial effect SHALL keep its cash, consumed and refundable amounts and lose only its intent amounts.

#### Scenario: Trashed child plan
- **WHEN** a child plan is trashed and still has an active component of 100
- **THEN** the component adds nothing to cash

### Requirement: Included child arithmetic
An included-in-parent child SHALL need an available parent chain: every ancestor up to the first non-included component MUST be selected and effective, or the child adds a missing-parent gap and takes no part in reclassification. A tax basis that lists a component and an included descendant of it MUST use the ancestor amount once. An included child larger than its parent at any present endpoint MUST be rejected with an invalid-value error. Reclassification between consumed and refundable SHALL subtract with interval bounds, low minus child high, target minus child target and high minus child low, and SHALL raise a negative low bound to zero. An included child with an unknown price SHALL add an unknown-cost gap only when the child kind and the parent kind differ in being a deposit.

#### Scenario: Tax on a parent and its included child
- **WHEN** a package of 100 has an included delivery of 30 and a 20 percent tax lists both as its base
- **THEN** tax is 20 and cash is 120

#### Scenario: Wider child range
- **WHEN** an item of 100 includes a deposit estimated [10, 30, 50]
- **THEN** consumed is [50, 70, 90] and refundable is [10, 30, 50]

#### Scenario: Child larger than parent
- **WHEN** an item of 100 includes a deposit of 150
- **THEN** evaluation throws an invalid-value error for an included cost above its parent

#### Scenario: Nested child under a trashed ancestor
- **WHEN** a deposit is included in an item that is included in a trashed component
- **THEN** both children add a missing-parent gap and evaluation does not throw

#### Scenario: Unknown included delivery
- **WHEN** an item includes a delivery with no price and both are not deposits
- **THEN** the estimate adds no unknown-cost gap

### Requirement: Optional costs and tax value rule
Selected components SHALL count in cash, consumed and intent totals whether or not they are required, because the required flag only governs completion. A tax basis flagged as included SHALL keep the tax component value equal to the basis amount times the rate and SHALL exclude that component from the totals.

#### Scenario: Optional component in cash
- **WHEN** a selected optional item costs 100
- **THEN** cash includes 100

#### Scenario: Included tax value
- **WHEN** a tax basis flagged included has a base of 100 and a rate of 20 percent
- **THEN** the tax component value is 20 and cash does not add it

### Requirement: Subscription lifecycle effect
Subscription cost SHALL use financial effect for price terms and recurrence terms, so archived terms keep their effect and trashed terms have none. Overlap validation of price terms SHALL ignore terms without financial effect. A recurrence rule that is not active (trashed or archived) on a subscription with financial effect SHALL give an unknown scheduled range and a gap that names the inactive recurrence rule, because the calendar expands only active rules. Archived recurrence terms SHALL give an unknown scheduled range and a gap that names the inactive recurrence terms.

#### Scenario: Trashed term and its replacement overlap
- **WHEN** a trashed price term overlaps the term that replaced it
- **THEN** evaluation succeeds and uses only the replacement

#### Scenario: Trashed recurrence rule
- **WHEN** an active subscription has a trashed recurrence rule
- **THEN** the scheduled range is unknown and a gap names the inactive recurrence rule

#### Scenario: Archived recurrence rule or terms
- **WHEN** an active subscription has an archived recurrence rule, or archived recurrence terms
- **THEN** the scheduled range is unknown and a gap names the inactive recurrence rule or terms, not a known zero

#### Scenario: Archived price term
- **WHEN** a slot date lies in an archived price term
- **THEN** the slot uses that term and no terms-missing gap is added

### Requirement: Subscription actual association
Association checks of actual links SHALL apply to active links of the evaluated subscription. Links without financial effect SHALL need only identity and space. A subscription with a counterparty SHALL accept only actuals with that counterparty. A subscription without a counterparty SHALL accept an actual with any counterparty. Global allocation caps SHALL still count all active links.

#### Scenario: Subscription without counterparty
- **WHEN** a subscription without counterparty links an expense that has a counterparty
- **THEN** evaluation accepts the link and counts its amount as actual

#### Scenario: Subscription with counterparty
- **WHEN** a subscription with counterparty A links an expense with counterparty B
- **THEN** evaluation rejects the association with an invalid-value error

#### Scenario: Trashed link with a changed counterparty
- **WHEN** a trashed link points to an actual whose counterparty changed
- **THEN** evaluation succeeds

### Requirement: Subscription schedule dates and capture
Subscription cost SHALL window scheduled slots, select price terms and report scheduled dates by the nominal slot date. A slot without effective terms SHALL add its nominal date to the scheduled dates. The result context SHALL capture the supplied occurrence records.

#### Scenario: Postponed slot
- **WHEN** a slot has nominal date 2026-01-31 and a due date moved to 2026-02-02
- **THEN** it is scheduled in January with the January price term and its reported date is 2026-01-31

#### Scenario: Slot without terms
- **WHEN** a slot has no effective price terms
- **THEN** scheduled dates include its date and a terms-missing gap is added

### Requirement: Subscription scheduled and actual views
The scheduled amount SHALL be the calendar charges of the period, past and future, and SHALL NOT be added to the actual amount. The actual amount SHALL be the linked paid charges of the period up to the cutoff.

#### Scenario: Paid past slot
- **WHEN** a past slot of 120 in the period is paid by a linked actual of 120
- **THEN** scheduled is 120 and actual is 120 as separate views

### Requirement: Subscription normalization date
Monthly normalization SHALL use the earlier of the cutoff and the period end as its date, and SHALL use the terms and the recurrence terms in effect on that date. When at least one price term and one recurrence term exist and all of them end before that date, the normalized monthly range SHALL be known zero without a gap. A missing term inside an open interval SHALL keep the normalization gap.

#### Scenario: Past period
- **WHEN** the period is 2025 and the cutoff is in 2026 with a different price term
- **THEN** the normalized monthly range uses the 2025 term

#### Scenario: Ended subscription
- **WHEN** all price terms and recurrence terms end before the normalization date
- **THEN** the normalized monthly range is zero and no normalization gap is added

### Requirement: Subscription discovery clusters and cadence
Discovery SHALL group accepted expense charges by merchant and currency, sort each group by amount and start a new cluster when an amount exceeds 4 times the smallest amount of the current cluster, so a variable price stays together. It SHALL read the cadence of each cluster from its distinct financial dates, so same-day charges do not break a series, and SHALL require at least three distinct dates. When the cluster has no cadence as a whole, discovery SHALL read the cadence from the longest run of dates that has one, if that run holds more than half of the dates, so a one-off purchase of a similar size does not hide a subscription. A monthly cadence SHALL take its nominal day as the largest observed day and accept a charge on that day or on the last day of a shorter month. One candidate SHALL exist per pattern; clusters of one merchant with the same cadence are merged into it. Each candidate SHALL list every charge of its clusters that lies on the dates of the cadence.

#### Scenario: Off-cycle purchase
- **WHEN** a merchant has monthly charges of 9.99 and one purchase of 49.99
- **THEN** discovery returns the monthly candidate of the 9.99 charges

#### Scenario: Mid-size one-off purchase
- **WHEN** a merchant has monthly charges of 9.99 and one purchase of 25 on another day
- **THEN** discovery returns the monthly candidate of the 9.99 charges only

#### Scenario: Two charges on one day
- **WHEN** four monthly charges of 9.99 have one extra 9.99 charge on one of the same days
- **THEN** discovery returns a monthly candidate that lists all five charges

#### Scenario: Month-end series from a short month
- **WHEN** charges fall on February 28, March 31, April 30 and May 31
- **THEN** discovery returns a one-month cadence

#### Scenario: Equally spaced unrelated amounts
- **WHEN** three charges of 5, 50 and 500 fall exactly 7 days apart
- **THEN** discovery returns no candidate

### Requirement: Subscription discovery tracking and median
Discovery SHALL take the actual links of tracked subscriptions and SHALL exclude charges with an active link from every cluster. The median of an even count of charges SHALL be the exact midpoint, and the candidate SHALL remain uncertain.

#### Scenario: Tracked subscription
- **WHEN** all charges of a regular merchant are linked to a subscription
- **THEN** discovery returns no candidate for that merchant

#### Scenario: Even-count midpoint
- **WHEN** the middle pair of four charges is 10.00 and 10.01
- **THEN** the target is 10.005 and the candidate is uncertain

### Requirement: Direction of ordering fields

A record field named rank SHALL order lower first: the lowest rank wins. A record field named priority SHALL order higher first: the highest priority is served first. No field SHALL use the word priority for the lower-wins direction. A classification rule and a budget rule SHALL carry a rank. A funding definition SHALL carry a priority. The documentation of each field SHALL state its direction.

#### Scenario: Budget rule field name

- **WHEN** a budget rule is built with rank 1
- **THEN** the rule exposes the value as `rank` and has no field named priority

#### Scenario: Funding definition field name

- **WHEN** a funding definition is built with priority 100
- **THEN** the definition exposes the value as `priority`, and a target with priority 100 is funded before a target with priority 0

### Requirement: Budget rule rank and lifecycle
Budget selection SHALL apply every budget rule that has financial effect. An archived rule keeps its effect; only a trashed rule is inert. Among the rules that match one component or split, the group with the lowest rank SHALL decide, the same direction as classification rules. Inside that group an exclusion wins over an inclusion and raises the review gap. When no rule matches, the slice is included unless an active inclusion rule exists. A trashed rule MUST NOT change the result.

#### Scenario: Archived rule keeps its effect
- **WHEN** the only include rule of a budget is archived and the ledger holds a matching expense 100 and an unmatched expense 40
- **THEN** spending is 100, not 140

#### Scenario: Lower rank wins
- **WHEN** an include rule with rank 1 and an exclude rule with rank 5 both match an expense 100
- **THEN** the expense is counted and no review gap is raised
- **AND** the same rules with the ranks swapped exclude the expense

#### Scenario: Equal rank conflict
- **WHEN** an include rule and an exclude rule with the same rank both match an expense
- **THEN** the expense is excluded and the period lists a "budget rule review" gap

#### Scenario: Trashed rule is inert
- **WHEN** a trashed exclude rule matches an expense 100
- **THEN** the expense is counted and no gap is raised

### Requirement: Cash-neutral deposit retention in plan actuals
Plan actual evaluation SHALL count the cash of a deposit once, at its deposit exposure. A retained deposit linked to a deposit cost with an active exposure SHALL add its share to consumed cost and MUST NOT add to gross paid cash. A deposit return SHALL add its share to refunded cash. Refundable exposure SHALL be the paid amount less the returned and retained settlements.

#### Scenario: Exposure, partial return and retention
- **WHEN** a deposit of 500 is paid, 300 is returned and 200 is retained, and each event is linked to the deposit cost with a matching settlement
- **THEN** gross paid is 500, refunded is 300, net cash paid is 200, consumed cost is 200 and refundable exposure is 0
- **AND** the ledger cash balance fell by 200 in total

### Requirement: Retained deposit is not a funding consumption
Funding use resolution SHALL accept a consumed funding use only for an outgoing actual component. A retained deposit moves no money, so it is not outgoing. A consumed funding use that names a retained deposit MUST fail with a missing reference error named "funding consumption actual". The funding that paid the deposit is consumed by the deposit exposure.

#### Scenario: Consumption of exposure and of retention
- **WHEN** a consumed funding use names a deposit exposure of 500
- **THEN** the use is effective
- **AND** a consumed funding use that names the retained deposit of 200 fails as a missing funding consumption actual

### Requirement: Retained deposit in account budgets
A budget SHALL count a retained deposit at its component amount as consumption, and SHALL select its accounts from the units named by its neutral movements.

#### Scenario: Account-restricted budget
- **WHEN** a budget selects one account and a retained deposit of 200 has a neutral movement on a unit of that account
- **THEN** the budget total includes 200

### Requirement: Obligation money entry precision
The due amount of an obligation and both amounts of a paid coverage SHALL have no more fractional digits than their currency allows. A higher-precision amount SHALL fail with precision loss when the terms or the coverage amounts are made. Calculated intermediate values keep exact rationals.

#### Scenario: Sub-minor due amount
- **WHEN** obligation terms with a due amount of 100.005 USD are made
- **THEN** construction fails with precision loss

#### Scenario: Minor-unit due amount
- **WHEN** obligation terms with a due amount of 100.00 USD are made
- **THEN** the terms are accepted unchanged

#### Scenario: Sub-minor coverage amount
- **WHEN** coverage amounts with an obligation money or actual money of 100.005 USD are made
- **THEN** construction fails with precision loss

### Requirement: Calendar override amount
The amount of a calendar override SHALL be positive and SHALL have no more fractional digits than its currency allows. In a repeating payment, the amount MUST have the currency of the terms that are effective on the nominal slot, or construction fails with a currency mismatch.

#### Scenario: Override in another currency
- **WHEN** a repeating payment with terms in USD has an override of 90.00 EUR for a slot of those terms
- **THEN** construction fails with a currency mismatch

#### Scenario: Sub-minor override amount
- **WHEN** an override amount of 90.005 USD is validated
- **THEN** validation fails with precision loss

### Requirement: Repeating payment due amount and its links
A repeating payment edit that changes the due amount of an obligation MUST be rejected when the active links of that obligation pay more than the new due amount. A record correction that lowers what a link pays is still accepted, because a read limits each link to what its record holds.

#### Scenario: Due amount lowered below its links
- **WHEN** an obligation of 100.00 has a link that pays 60.00 and an edit sets the due amount to 50.00
- **THEN** the edit fails with an out-of-range error and the stored payment is unchanged

#### Scenario: Due amount lowered to its links
- **WHEN** the same edit sets the due amount to 60.00
- **THEN** the edit is accepted and nothing remains to pay

### Requirement: Plan cost estimate revisions and expiry
A plan cost input SHALL accept estimate revisions. Each revision MUST belong to the input space and MUST name a component of the input. A revision with financial effect for a component priced by a unit price MUST be rejected with an invalid value. The effective revision of a component is the revision with financial effect, observed before the end of the cutoff day in UTC, that has the latest observation time. Equal observation times SHALL select the higher record revision, then the lower revision ID. The effective revision replaces the estimate range of its component. When the expiry time of the effective revision is earlier than the start of the cutoff day in UTC, the result SHALL list the gap "expired estimate" followed by the component ID, with the cost kind of the component, and SHALL keep the values. A trashed revision, a revision observed after the cutoff day and a component without revision MUST NOT change the result. Each revision SHALL be a captured input with its observation time, expiry time and range. The day bounds SHALL be in UTC, because a financial date has no zone and the same records MUST select the same revision on every device.

#### Scenario: Evening observation west of UTC
- **WHEN** a revision is observed at 20:00 on the cutoff day in a zone 8 hours behind UTC
- **THEN** its observation time is after the end of the cutoff day in UTC, and the revision is effective from the next cutoff day

#### Scenario: Effective revision prices the component
- **WHEN** a component has the estimate target 100 and two revisions observed on different days with targets 120 and 150
- **THEN** the target of the component is 150, the target of the later revision

#### Scenario: Expired revision
- **WHEN** the effective revision expired the day before the cutoff day
- **THEN** the values use the revision range and the result lists "expired estimate" with the component ID

#### Scenario: Expiry on the cutoff day
- **WHEN** the effective revision expires during the cutoff day
- **THEN** the result lists no expired estimate gap

#### Scenario: Revision of a unit-priced component
- **WHEN** an active revision names a component priced by a unit price
- **THEN** the evaluation fails with an invalid value

#### Scenario: Trashed or future revision
- **WHEN** the only revision is trashed, or observed after the cutoff day
- **THEN** the component keeps its own estimate range and the result lists no expiry gap for it

### Requirement: Bounded card funding validation

Card funding validation, the funding evaluation that it relies on, and the acceptance of a card request SHALL look up allocations, uses, bindings, account units, accounts, reserve targets and reassignment records in indexes built once per read. Their cost SHALL grow linearly with the number of links, allocations and uses, and the results MUST equal the results of a per-link search.

#### Scenario: Card with many links

- **WHEN** a card has 300 purchases that each moved 10 from an envelope to the card reserve and 100 repayments that each consumed 10 of a reserve allocation
- **THEN** the card summary completes within the test time limit
- **AND** the reserve is 3000, the unreserved debt is 2000 and the assigned amount is 6000
- **AND** accepting one more purchase keeps all 400 links and adds one

### Requirement: Bounded budget category selection

A budget evaluation SHALL build its category lookup once and SHALL read the categories of a split in time that depends on the depth of its category, not on the number of events. A rule that names a category SHALL select the events of that category and, unless the selection turns descendants off, of every descendant category.

#### Scenario: Category rules over many events

- **WHEN** a budget reads 2000 events that are spread over 200 leaf categories under two roots, and a rule names the first root
- **THEN** the period spending is 1000
- **AND** a rule that names the first child of that root selects 100
- **AND** the same rule with descendants turned off selects nothing

### Requirement: Card funding coverage with one conversion per link
Card funding validation SHALL convert each link amount once for each coverage check of its actual and SHALL use that one value for the actual total and the card total. The coverage results and errors MUST equal those of a conversion for each total.

#### Scenario: One purchase paid by two cards
- **WHEN** a purchase of 100 USD is paid 60 USD by the first card and 40 USD by the second card, and links reserve 30 USD and 30 USD for the first card and 40 USD for the second card
- **THEN** the summary of the first card has a reserve of 60 USD
- **AND** a request for 0.01 USD more for the first card fails with the card actual reserve coverage error
- **AND** when the purchase moves 50 USD on each card, the summary of the first card fails with the card actual reserve coverage error

#### Scenario: Purchase cap across two cards
- **WHEN** 30 USD of the same purchase is consumed directly and links reserve 30 USD for the first card and 40 USD for the second card
- **THEN** a request for 0.01 USD more for the first card fails with the card actual reserve coverage error, although the first card holds only 30 USD of its 60 USD

### Requirement: Durable local subscription owners
The application SHALL retain subscriptions in the accepted financial snapshot through a typed owner command. The owner SHALL retain its Subscription, recurrence rule and anchored dated terms, dated original-currency charges, declared service intervals, reporting currency and explicit review horizon. Owner creation, correction and tracking lifecycle SHALL use the current trusted full calculation basis, owner revision, original command identity and common retained review boundary. They SHALL not create an actual charge, account movement, payment evidence, merchant cancellation or autopayment authority.

#### Scenario: Save an annual forecast without creating cash effects
- **GIVEN** accepted original-currency cash500 and no subscription owner
- **WHEN** the person reviews one yearly subscription with charge120, one explicit anchor and declared annual terms
- **THEN** acceptance and relaunch preserve one owner and all typed dated identities, scheduled120 and normalized monthly10 remain separate from linked recorded actual0, and cash remains500
- **AND** an unknown charge remains a named calculation gap rather than a known zero

#### Scenario: Correct dated terms without replacing the original history
- **GIVEN** an accepted subscription and its dated charge and recurrence identities
- **WHEN** the person reviews a name or a price/schedule change with an explicit Apply from date, timezone and missing-day policy
- **THEN** the command captures the original owner and full basis, retains prior terms and identities, and changes only the declared later forecast
- **AND** cash and recorded events remain unchanged; stale scope, revisions or changed-payload retry reject before a new effect

#### Scenario: Persist local renewal pause resume and end
- **WHEN** the person reviews a pause interval, resumes from an explicit date, or ends local renewal tracking on a declared date
- **THEN** the accepted recurrence terms and detailed history preserve those dates and original owner identities across relaunch, and SubscriptionCostEngine supplies the resulting schedule and service normalization
- **AND** archived owners remain recoverable with their financial history; restoring tracking does not infer a merchant reactivation or payment
- **AND** the native command explains that local tracking does not pause, cancel or pay the merchant

#### Scenario: Keep source facts and outcome recovery
- **WHEN** subscription save fails, acknowledgement is unknown, another command changes the source, or the app restarts
- **THEN** retention and replay keep the original immutable command and full basis, failed persistence leaves the prior accepted snapshot intact, and receipt reconciliation produces no duplicate owner or cash effect
- **AND** native hidden mode masks retained names, original charge values and financial direction; current-format backup and private restore retain the typed owner with imported receipts as read-only provenance

#### Scenario: Retain an unknown original price currency without inferring a conversion
- **GIVEN** an unknown USD charge and EUR reporting currency
- **WHEN** the owner is reviewed, saved, relaunched, backed up or privately restored
- **THEN** every dated price term retains its explicitly selected original USD currency independently of its unknown amount and EUR reporting currency
- **AND** known monetary bounds must match that original currency; no value is relabeled or converted without accepted exchange evidence
- **AND** original and proposed owner state, price currency and declared service kind remain reviewable with exact retained source basis

#### Scenario: Retain the reviewed subscription clock and original state
- **WHEN** a local owner command is retained and the app restarts or its display timezone changes
- **THEN** the closed command retains the exact original and proposed plans, full trusted source basis, financial cutoff, captured timezone and preparation time
- **AND** recovery renders the same original and proposed dated facts and calculation cutoff without creating another command or using the current display clock
- **AND** a new dispatch checks the captured financial day, source generation and original owner; an exact already accepted receipt is resolved before date freshness, while store identity, principal and access remain required
- **AND** the retained envelope requires the same full basis as its subscription intent, and the payload digest includes the explicit original term currency and captured review clock

### Requirement: Executable waits and decisions
Waits SHALL attach to purchase plans, retain local start and end, fixed tier, optional ratings, reasons and extensions. Outcomes SHALL retain early decisions and last price. Buy SHALL present eligible candidates without selecting one and create an expense only through Add new and Save. Confirmed skips SHALL create not-spent estimates separate from confirmed goal funding. A later bought link SHALL cancel its skip estimate.

#### Scenario: Wait across clock change
- **WHEN** a 240.00 wait starts 22 Oct at 19:30 in Europe/Berlin
- **THEN** it ends 29 Oct at 19:30 and a price edit to 80.00 cannot shorten it

#### Scenario: Confirm actual
- **WHEN** a 240.00 plan started 22 Oct has an eligible 228.00 expense on 30 Oct and an ineligible 270.00 expense
- **THEN** only the eligible candidate is offered and variance -12.00 appears only after confirmation

### Requirement: Executable purchase reviews and patterns
Linked actuals SHALL be reviewable at every amount. Selected-category actuals SHALL use the 50.00 threshold and day-14 review. Return dates SHALL reject a date before purchase, retain a two-day reminder and route to the existing refund form while open. Edits SHALL preserve answers; refunds SHALL mark them refunded and remove pending return reminders; deletion SHALL remove answers from rates. Patterns SHALL group by category, payee, weekday, time band and days since confirmed income, require five answers for a rate, and link each figure to its records. Small purchases SHALL show count and net total without a savings projection.

#### Scenario: Threshold and correction
- **WHEN** a linked 30.00 actual and selected-category 49.99 and 50.00 actuals are reviewed
- **THEN** the linked 30.00 and the 50.00 qualify
- **AND** deleting one of five answered actuals changes its group to 4 of 5 answers without a rate

### Requirement: Executable commitments and challenges
Commitments SHALL support scoped wait thresholds and weekly/monthly category caps. Stricter changes SHALL take effect immediately; every loosening, pause or deletion SHALL take effect after 48 elapsed hours and allow cancellation. Challenges SHALL evaluate actuals and unreviewed captures with Over before Unknown before On track, expose source records and day states, and never create money or block entry.

#### Scenario: Delayed cap change
- **WHEN** a cap of 100.00 is raised to 150.00 on 13 Oct at 14:00
- **THEN** 100.00 remains effective until 15 Oct at 14:00 unless cancelled
- **AND** a lower cap of 80.00 applies immediately

### Requirement: Executable system purchase handoffs and recovery
Offline system surfaces SHALL request missing intent fields, render without writes, and require confirmation for decisions. Wallet feedback SHALL say Not confirmed, deduplicate event identity, keep declined drafts out of totals and create nothing on timeout. Reminder topics SHALL have generic private text and actionable denied delivery. Every family surface SHALL honor hidden amounts and current-space roles. Failed or stale writes SHALL preserve input and prior state; a retry SHALL have one effect.

#### Scenario: Cancel and declined tap
- **WHEN** an intent confirmation is cancelled or a declined Wallet draft is rejected
- **THEN** plans, actuals and balances stay unchanged
- **AND** a repeated Wallet event creates only one draft

### Requirement: Budget input completion retains the unfinished editor
The native Budget editor SHALL expose exactly one localized Done input action while a field has input focus. The action SHALL be enabled and hittable, have a complete native target of at least 44 by 44 points inside the actual app viewport, and release input focus and the software keyboard through one normal activation. It SHALL preserve the entered values and the open editor without saving or bypassing validation. The input action SHALL disappear when editing ends. At regular height it SHALL use the form-owned footer above Save. During compact-height focused input, Done and Save SHALL use the owning native navigation bar once, retaining their actions, identifiers and eligibility; the footer SHALL return when input ends.

#### Scenario: Complete real Limit input
- **WHEN** real accepted-account setup opens a fresh English Budget form and its native Limit field receives `150`
- **AND** Name and Currency remain unfinished
- **THEN** exactly one Done button is enabled, hittable, at least 44 by 44 points and fully inside the app viewport
- **AND** one normal activation satisfies the original bounded keyboard-disappearance predicate
- **AND** Limit remains exactly `150`, the editor stays open, no Saved state appears, Save remains disabled and Done disappears

#### Scenario: Complete input at the largest accessibility text size
- **WHEN** the same real setup and Limit input run at the largest supported accessibility text size
- **THEN** the same complete-target, keyboard, retained-input and unsaved-editor requirements hold without a font cap or alternate activation coordinate

#### Scenario: Complete a second editing session
- **WHEN** the same Limit field is focused again after the first successful completion
- **THEN** exactly one enabled, hittable Done action reappears with the same minimum target and viewport containment
- **AND** one normal activation dismisses the keyboard, removes Done and keeps Limit `150` and the unfinished editor intact

#### Scenario: Preserve localized and invalid numeric input
- **WHEN** a Budget numeric field receives a locale-valid decimal such as English `150.25` or Russian `150,25`
- **THEN** input completion retains its raw text and the existing exact parser determines its value without changing the amount or currency
- **WHEN** the field instead contains incomplete or invalid input, such as a trailing decimal separator or an exponent
- **THEN** the raw text remains available for correction and input completion does not enable an invalid save or bypass validation
- **AND** the same rules apply to the optional Rollover cap

#### Scenario: Complete active input after rotation
- **WHEN** a person rotates from portrait to landscape with Limit `150` and its software keyboard active
- **AND** then starts another editing session and rotates back to portrait
- **THEN** the native fixture reaches Limit within eight scroll movements, toward the beginning when it is above the modal navigation bar and toward the end when it is below the editor viewport
- **AND** that pre-focus positioning viewport is the actual Form and window intersection below its owning navigation bar and above the footer Save action
- **AND** when an exposed field lies outside that viewport, each movement aims its center at the actual viewport center with slow native velocity and a 0.1-second terminal hold, retaining 44-point touch insets without a minimum travel distance
- **AND** each movement retains its before/after native field and viewport geometry without changing the eight-movement bound or final full-window, full-viewport and hittability assertions
- **AND** each orientation retains the exact raw input and one fully visible, enabled, hittable Done target of at least 44 by 44 points
- **AND** one normal Done activation in each orientation dismisses the keyboard without saving or closing the editor

#### Scenario: Exercise settled native input before Budget commands
- **WHEN** a native Budget journey completes Name input before choosing Currency
- **THEN** it uses the real Done action, proves Name retention and keyboard dismissal, and activates Currency only after native readiness
- **AND** it waits for the registered EUR option before its single activation and verifies the selected currency
- **WHEN** the journey completes numeric input
- **THEN** it waits for actual numeric keys and the complete native Done target before its single activation
- **AND** exact raw input, Save predicates and all later public assertions remain unchanged

#### Scenario: Replace existing Budget input through native software editing
- **WHEN** an original Save/edit or restored-draft journey corrects a prefilled numeric field
- **THEN** actual numeric keys and native field readiness precede one native edit-menu request and one Select All activation followed by disappearance of that same command
- **AND** native typing replaces the exact previous raw value with the exact requested raw value without caret assumptions or programmatic assignment
- **AND** all original Save, relaunch, draft and account-retention assertions remain required
- **AND** intermediate diagnostic captures, sleeps, retry taps and alternate selection routes are not used to stabilize that editing sequence

### Requirement: Budget active input remains visible through rotation
The Budget editor SHALL keep its complete active field and its visible label below its owning navigation bar, clear of input actions and above the software keyboard and its visible prediction or accessory regions after rotation. It SHALL retain input focus, exact raw text and editor identity. Done SHALL keep its native minimum target and one-activation behavior; Save validation and privacy rules SHALL remain unchanged.

#### Scenario: Rotate active Limit to landscape and back
- **WHEN** a person enters `150` in Limit with the software keyboard active, rotates to landscape, then refocuses Limit and rotates back to portrait
- **THEN** the complete active Limit value and label frames remain in the Form/window intersection below navigation, clear of Done and Save and above the keyboard and its actual prediction/accessory regions in each orientation
- **AND** keyboard focus and exact `150` remain, with one complete enabled hittable Done target and one complete Save target, each at least 44 by 44 points with complete visible command labels
- **AND** one native Done activation ends the keyboard session without saving or closing the editor

#### Scenario: Retain larger-text input completion
- **WHEN** the Budget editor receives Limit input at the largest supported accessibility text size and rotates to landscape and back
- **THEN** the complete active input and its label remain visible and the native completion action remains reachable in both poses without capping text size
- **AND** completion preserves exact raw input, the unfinished form and its original Save eligibility

#### Scenario: Use compact-height native commands
- **WHEN** an input is focused in the native compact vertical size class
- **THEN** the owning navigation bar presents the same Done and Save actions once, with their original identifiers and Save eligibility
- **AND** the footer returns after completion or when height is regular, without recreating the Form or changing raw input or focus

#### Scenario: Preserve unfinished and protected input
- **WHEN** the layout adapts while Budget fields are unfinished or private input is protected
- **THEN** layout changes do not change input values, focus identity, privacy permissions or Save eligibility
- **AND** existing privacy transitions continue to clear protected input focus when required

#### Scenario: Reposition the active row after native viewport changes
- **WHEN** rotation or keyboard avoidance changes the Budget Form size or native safe-area insets while an input remains focused
- **THEN** layout handling keeps the complete focused row, including its label, in the usable native editor viewport
- **AND** layout observation does not write focus or raw input, recreate the Form, add a timer or delay, or apply measured safe-area insets as new layout padding
- **AND** one Form size/safe-area signature excludes scroll offset and targets the same stable focused-row identity

#### Scenario: Exact money input and actual keyboard accessories
- **WHEN** a person enters a raw Budget amount with the software keyboard active
- **THEN** automatic spelling corrections do not replace that raw amount
- **AND** the complete active amount and label remain clear of every visible native keyboard prediction/accessory region, whether autocorrection settings hide that region or leave it present
- **AND** the field keeps its existing supported characters, exact raw input, focus and validation rules

#### Scenario: Read the complete compact completion command
- **WHEN** a focused Budget input uses compact native navigation actions at the largest supported text size
- **THEN** the native Done and Save labels remain visibly complete without font caps or truncation
- **AND** actual captured Done pixels retain the complete localized command independently of its accessibility label and minimum target frame

#### Scenario: Measure visibility on the actual capture grid
- **WHEN** the native accessibility frames differ at a shared visible boundary only by an amount that has no pixel on the captured window grid
- **THEN** containment and obstruction checks compare those frames projected to that actual capture scale
- **AND** any complete physical pixel outside the viewport or inside an obstruction still fails at both 2x and 3x scales
- **AND** native Done and Save minimum width and height remain checked against the raw 44-point floor, while all focus, raw-input, lifecycle and visible-text assertions remain unchanged

#### Scenario: Arrange the next focus within the clear viewport
- **WHEN** the first Done activation completes and the next Limit focus requires native scrolling below its navigation bar and above footer Save
- **THEN** at most eight native movements target the exposed field center at the actual viewport center using slow velocity and a 0.1-second terminal hold
- **AND** 44-point touch insets constrain endpoints without imposing a minimum travel distance
- **AND** before/after movement receipts and the existing complete-window, complete-viewport, hittability, raw-input, Done, Save and OCR requirements remain unchanged

### Requirement: Hidden planning owner names
Native budget and goal surfaces SHALL show user-entered owner names with each digit, each separator inside a number and each adjacent sign as "•" before visible and accessibility output when amounts are hidden (owner decision 2026-12-17). This SHALL apply to root rows, detail titles and assignment, recorded-spending matching and release review headers. The stored and entered original names SHALL remain exact and become available again when amounts are shown.

#### Scenario: A planning name contains a financial value
- **GIVEN** an accepted budget or goal name contains an amount or financial direction
- **WHEN** the person hides amounts and opens its detail or funding review
- **THEN** neither visible nor spoken owner labels include a digit of the original name, while its words stay
- **AND** showing amounts again restores the original name without editing the accepted owner or its financial effects

#### Scenario: Hidden planning owner labels mask digits of each script
- **WHEN** English or Russian hidden mode displays a budget or goal name in a financial route
- **THEN** each digit of any script shows as "•", independent of the interface language

### Requirement: Names in the review of an unfinished change
With hidden amounts, the review of an unfinished change SHALL show and speak the name of a budget, a goal, a repeating payment, an account, a debt, a parent category and a space. Each digit of the name, each separator inside a number and each adjacent sign SHALL show as "•" (owner decision 2026-12-24). Amounts, reasons and notes SHALL stay hidden. The name of a subscription SHALL stay hidden.

#### Scenario: Unfinished goal with a number in its name
- **GIVEN** a goal "Retained review 300" with a failed save
- **WHEN** amounts are hidden and the person opens its unfinished change
- **THEN** the review shows "Retained review •••" and no digit of the name or of the target amount

### Requirement: Retained owner names remain private until deliberate replacement
Native Budget, cash budget, Goal and Debt owner editors SHALL preserve the exact accepted or retained raw name while showing no original saved name in hidden mode. Only a newly typed replacement in the currently focused name field SHALL be displayed. Focus alone SHALL NOT reveal, erase or append to the original. Blur, hiding, review and a changed source value SHALL remask the field without losing raw input or changing financial identity.

#### Scenario: Opening a hidden owner Edit preserves the original
- **WHEN** an accepted owner's saved name contains financial text and Edit opens with amounts hidden
- **THEN** the field's visible and accessible value is empty
- **AND** focus alone leaves the original raw name intact and hidden

#### Scenario: Explicit replacement is temporary visible input
- **WHEN** the person types a replacement in the focused hidden name field
- **THEN** the replacement becomes the raw draft name and is visible only in that active field
- **AND** keyboard Done or review masks it again without dropping the draft value
- **AND** a programmatic source-name change cannot reuse prior typed permission

#### Scenario: Discard keeps accepted owner and cash
- **WHEN** the person discards a hidden Edit after typing a replacement
- **THEN** the accepted original name and financial balance remain unchanged after relaunch
- **AND** no replacement owner or accepted financial command is created

### Requirement: Native subscription payment
A subscription page SHALL show the latest charge on or before today as not paid when no linked record is dated from 7 days before that charge, or from the middle of a cycle shorter than 14 days, and SHALL offer Mark as paid. A linked refund SHALL NOT count as a payment. When that charge has two or more records and one of them is dated before it, the first one SHALL count for the previous charge if that charge has no record. A paused or ended subscription SHALL show no charge as not paid. Mark as paid SHALL show the amount, the date, and the account before Save, and the date SHALL be in that window and not after today; the account SHALL be the payment account of the subscription, or else the only account in the currency of the charge. Save SHALL add one expense with the payee and category of the subscription and SHALL link it to the subscription in one command: the book gets both changes or neither. When the outcome of Save is unknown, the form SHALL say so, and the next Save SHALL retry the same command. The list of records to link SHALL show, by default, the records with the payee of the subscription, or with an amount in the price range of the subscription when it has no payee, from 7 days before the forecast period; the person can show all records.

#### Scenario: Mark a charge as paid
- **WHEN** a monthly subscription of 7.00 EUR is due on 22 Sep and the person selects Mark as paid on 24 Sep and saves
- **THEN** the book holds one expense of 7.00 EUR on 22 Sep that is linked to the subscription, and the charge no longer shows as not paid

#### Scenario: Another device adds a record at the same time
- **WHEN** a payment and an unrelated record from another device merge
- **THEN** the merged book holds the record, the expense and its link
- **AND** a payment that merges after a change of the same subscription is a sync conflict as a whole

#### Scenario: Save fails
- **WHEN** the book refuses the command of Mark as paid
- **THEN** the book holds no new expense and no new link, and a second Save cannot add a second expense

#### Scenario: Records to link
- **WHEN** a subscription of 7.00 EUR with no payee has records of 40.00 and 7.00 after its start and one of 7.00 three months before it
- **THEN** the records to link show only the 7.00 record after the start

### Requirement: Native subscription review and save
The review step of a subscription SHALL show the name, the price, the repeat, and the next charge, with the full facts behind All details. After a save the form SHALL close. The detail page SHALL keep the full facts behind All details, SHALL show only one of Pause and Resume, and SHALL show no row for an unknown low or high estimate. The Details group of the page SHALL show the type, the category, the payment account, and the website only when the subscription has them.

#### Scenario: Review a new subscription and save it
- **WHEN** a person enters a new subscription, opens the review step, opens All details, returns, and saves
- **THEN** the review shows the name, the price, the repeat, and the next charge, All details shows the full facts, and the form closes after the save

### Requirement: Native subscription facts remain readable
Read-only native subscription values, dates, currency, lifecycle context and necessary explanations SHALL meet the DESIGN.md regular-text4.5:1 contrast floor on their actual rendered canvas. This SHALL preserve exact values, privacy, layout and accepted financial meaning.

#### Scenario: Light paused subscription retains readable exact facts
- **WHEN** a real accepted annual180EUR subscription is paused with normalized15EUR/month and recorded0/scheduled0
- **THEN** each exact value leaf and necessary explanation meets4.5:1 on the light canvas
- **AND** accepted account cash remains500EUR after relaunch

#### Scenario: Hidden and unavailable facts preserve their meaning
- **WHEN** the same facts are hidden, missing or retained in an owner review
- **THEN** existing masked/unavailable/original/proposed meanings and combined identities remain unchanged
- **AND** the read-only foreground remains semantic primary rather than reducing regular text contrast

### Requirement: Same-day subscription corrections preserve retired child provenance
A reviewed subscription correction that applies from the first effective day SHALL retire replaced price and recurrence children without dropping their identities or creating overlapping financial effects. The closed reviewed-subscription command SHALL permit retirement only for exact existing children and preserve their retirement on later owner edits. Generic record removal protection SHALL remain intact; new children cannot arrive pre-removed, and retirement must use the captured preparation instant. No correction SHALL rewrite the review operation, digest, full basis, cutoff or time zone to bypass validation.

#### Scenario: First-day annual subscription correction
- **GIVEN** an accepted annual EUR 120 subscription begins on the current financial day with normalized monthly EUR 10 and cash EUR 500
- **WHEN** a correction on that same day changes its annual charge to EUR 180 and is reviewed and accepted
- **THEN** the original price and recurrence identities remain retired, replacement children provide annual EUR 180 and monthly EUR 15, and the owner remains unique after reopen and identical retry
- **AND** actual charges remain zero and cash EUR 500 is unchanged

#### Scenario: Invalid removed subscription children
- **WHEN** a new owner contains an already removed child, or an existing child retirement uses another instant
- **THEN** the financial command is rejected without weakening the generic removed-record guard or changing the accepted owner

### Requirement: Subscription decision points

Core SHALL derive the decision points of the subscriptions of a space inside a
60-day horizon from today. Decision points SHALL be ordered by decide-by date.
Ended and archived subscriptions SHALL have no decision points, and a cancelling
subscription SHALL have no renewal decision point.

#### Scenario: Monthly renewal

- **WHEN** a monthly subscription charges inside the horizon without a price change
- **THEN** its charges are listed and no decision point is derived

### Requirement: Subscription decision point kinds

A decision point SHALL be a trial that converts (decide by the trial end), a
price change of the effective terms (decide by the day before it starts), a
renewal of a subscription with four or fewer charges a year (decide by the day
before the charge), a fixed term that ends (decide by its end), or an account
expiry of the paying account of a charging subscription (decide by the expiry
date).

#### Scenario: Announced price change

- **WHEN** a monthly subscription has terms of 12.99 EUR and later terms of 15.99 EUR from 2026-11-22, and today is 2026-09-24
- **THEN** a price-change decision point with decide-by date 2026-11-21 names both amounts and an increase of 23 percent

#### Scenario: Large renewal

- **WHEN** a yearly subscription charges 99.00 EUR on 2026-11-15
- **THEN** a renewal decision point has decide-by date 2026-11-14

### Requirement: Subscription charge check

Core SHALL compare each expected slot of the first effective terms from the
start of the current month to today with accepted expense actuals that have no
active subscription link, in the same space and currency. A candidate SHALL have
the counterparty of the subscription when the subscription has one, and
otherwise the payee name of the subscription, and its financial date SHALL be
within 3 days of the nominal slot date.

#### Scenario: Subscription without a known start

- **WHEN** a subscription was added without a start date or is in a trial
- **THEN** it has no expected past slots and no check result

### Requirement: Subscription charge check results

The result SHALL be matched when one candidate has the effective amount, amount
differs when one candidate has another amount, multiple when more than one
candidate exists, waiting when no candidate exists and the window has not
passed, and not found otherwise. One actual SHALL be a candidate for one slot
only. The check SHALL NOT create a link, change a status, or count a candidate
as paid.

#### Scenario: Different amount

- **WHEN** a slot of 24.90 EUR on 2026-09-02 has one candidate of 27.90 EUR on the same day
- **THEN** the result is amount differs by 3.00 EUR more than planned and no link exists

#### Scenario: Repeated charge

- **WHEN** a slot of 12.99 EUR on 2026-09-22 has candidates on 2026-09-22 and 2026-09-23
- **THEN** the result is multiple with both dates

### Requirement: Subscription usage review

A subscription SHALL keep the last usage answer of the person, yes or no, with its date. A live subscription SHALL be due for review when it has no answer or its last yes is older than 90 days. A no SHALL include the subscription in the could-save total with its normalized yearly cost when a rate exists. An answer SHALL NOT pause, cancel, or end a subscription.

#### Scenario: Not used

- **WHEN** the person answers no for a monthly subscription of 12.99 EUR
- **THEN** the could-save total includes 155.88 EUR a year and the subscription stays active

#### Scenario: Recent yes

- **WHEN** the last yes is 72 days old
- **THEN** the subscription is not due for review

### Requirement: Subscription type and overlap

A subscription SHALL store one type from video, music, cloud storage, mobile, internet, software, learning, fitness, food, transport, insurance, and other. A service or a service template SHALL set the type, a subscription without them SHALL start as other, and the person SHALL be able to change it. Two or more live subscriptions of one type SHALL form an overlap, except for other and insurance.

#### Scenario: Two video services

- **WHEN** two active subscriptions have the type video
- **THEN** one overlap of type video lists both with their normalized monthly cost

#### Scenario: Two insurances

- **WHEN** two active subscriptions have the type insurance
- **THEN** no overlap is reported

### Requirement: Subscription payment exposure

Core SHALL group the charging subscriptions of a space by paying account with
their count and their normalized monthly amounts. The normalized amount SHALL
use the price and the schedule in force on the first day from today on which
both apply. The monthly totals of a group
SHALL stay per currency: Core MUST NOT convert a subscription amount and MUST
NOT assume a rate between currencies. A subscription whose current terms have no
price SHALL be counted separately and left out of the totals.

#### Scenario: Two currencies on one account

- **WHEN** one account pays subscriptions of 10.00 USD and 30.00 GEL a month
- **THEN** its group has the monthly totals 10.00 USD and 30.00 GEL and no converted amount

#### Scenario: Unknown price

- **WHEN** a charging subscription has current terms without a price
- **THEN** its account group counts one subscription without a price and its totals exclude it

#### Scenario: First charge after today

- **WHEN** a price of 9.99 starts today and the schedule of the subscription starts four days later
- **THEN** the subscription is priced at 9.99 a month and is not counted as without a price

### Requirement: Paying account expiry decision points

An account MAY have an expiry date; when it is inside the decision horizon, each
charging subscription paid from it SHALL have an account-expiry decision point.

#### Scenario: Expiring card

- **WHEN** the paying account of an active subscription expires on 2026-10-31 and today is 2026-09-24
- **THEN** the subscription has an account-expiry decision point with decide-by date 2026-10-31

### Requirement: Native subscription setup from a service or the records
Add subscription SHALL offer the services of the bundled catalog, generic templates, a custom subscription, and the repeating charges found in the records. A service or a template SHALL fill the name, the type, and the repeat and SHALL NOT suggest a price. With no search text the page SHALL offer the common services of the world and of the region of the person. A search SHALL match the name of a service and its other names, and SHALL put an exact name first. A service that an active subscription has SHALL open that subscription. A found charge SHALL become a subscription only when the person picks it, and no payment SHALL be added.

#### Scenario: Pick a found charge
- **WHEN** three monthly 9.99 EUR expenses of one payee are found and the person adds them
- **THEN** one subscription for that payee charges on the same day each month and the ledger has no new expense

#### Scenario: Find a service by name
- **WHEN** the person types "нетфликс" and picks the first result
- **THEN** the form has the name Netflix, the type video, a monthly repeat, and no price

### Requirement: Service of a subscription
A subscription MAY store the identifier of one service of the bundled catalog. The person SHALL be able to choose, change, and remove it in the form. The mark of the service SHALL stand for the subscription in each list, on its page, in the calendars, in the Upcoming widget, and in a record that is linked to it. A service with no drawing SHALL show its first letter. A label in a chart or in the review SHALL show the mark in its circle, and the first letter of the name when the service has no drawing or the subscription has no service. When amounts are hidden, the mark of a subscription SHALL show no service. The app SHALL NOT load a service list or a logo from the network. A found charge SHALL get a service only when its payee has the exact name of one service.

#### Scenario: A linked payment
- **WHEN** a payment of a subscription of Netflix is recorded and linked
- **THEN** its row in Transactions has the mark of Netflix, and an unlinked record keeps the mark of its category

#### Scenario: Archive and restore
- **WHEN** a space with a subscription of Netflix is exported and restored
- **THEN** the restored subscription has the same service

### Requirement: Native subscription reactivation
An active subscription whose terms have ended SHALL start again with the same identity from today or later. Earlier terms and recorded payments SHALL stay. A subscription that still charges SHALL NOT reactivate.

#### Scenario: Reactivate an ended plan
- **WHEN** a plan ended on 2026-08-31 reactivates from 2026-10-01 at 13.99 EUR
- **THEN** it keeps its identity and both terms and charges again

### Requirement: Native subscription reminders and website
A subscription SHALL keep a reminder of standard, off, or 0 to 30 days before a charge, and an optional https website. The reminder schedule SHALL plan reminders for charges in the next 60 days and SHALL skip a reminder day before today. Opening the website SHALL ask first.

#### Scenario: Reminder lead time
- **WHEN** today is 2026-09-24 and a subscription with a 3-day reminder charges on the 26th
- **THEN** the first reminder is on 2026-10-23, because 2026-09-23 is past

### Requirement: Native waiting list
The native app SHALL keep purchase waits with a fixed tier from the price, an end at the same local time in the zone of the start, optional desire ratings, and an outcome of bought, skipped, or removed. A price edit SHALL NOT shorten a wait. A decision before the end SHALL be recorded as early. Buy SHALL offer candidates and link only a confirmed one. The decide page of a waiting purchase SHALL repeat the answer of the purchase check while the wait is open.

#### Scenario: Wait across a clock change
- **WHEN** a 240.00 EUR wait starts on 2026-10-22 at 19:30 in Europe/Berlin
- **THEN** it ends on 2026-10-29 at 19:30 local time, and a price edit to 80.00 keeps that end

### Requirement: Native purchase reviews and patterns
The native app SHALL ask "Was it worth it?" 14 days after an expense that a wait bought, at any amount, or an expense of 50 or more in a selected category. Before that day the section SHALL list the purchase with the date of the question and SHALL let the person answer at once. Patterns opened from Analytics SHALL show the results only, with the title Purchase patterns; the settings stay on the page of Purchase decisions. A return-by date before the purchase SHALL be refused; an open window SHALL plan a reminder two days before. Patterns SHALL show a not-worth-it rate only from five answers.

#### Scenario: Group below five answers
- **WHEN** a time band has four answered purchases
- **THEN** it shows the answer count and no rate

### Requirement: Native commitments and challenges
The screens SHALL name a commitment a spending rule. With no rule, the list SHALL show the two kinds of a rule, a category cap and a wait before buying, as two choices, each with the mark that a rule of this kind has and with no progress on it; a choice SHALL open the form with its kind. With a rule, the list SHALL have one command to add a rule. The list SHALL show no explanation paragraph.

A cap SHALL show a thread with the spending of its period and a post at the limit. A forecast that crosses the limit SHALL show as dashes with its amount in words. A thread with an unknown amount SHALL be dashed. A cap that is over SHALL show the part after the post and the amount over, with its symbol, in the color of a negative value. A wait rule SHALL show its days as ticks and SHALL name the open wait at or above its amount that ends first, with its days left. The place of a wait on the ticks SHALL be its time left on the scale of the rule: a wait with more time left than the days of the rule stays at the start. An open wait in another currency with no rate SHALL not be in the rule. Hidden amounts SHALL show an empty thread and no wait.

A pending change SHALL be below its rule with no line between them. It SHALL show the new rule, Paused, or Deleted, the time until it applies, such as "in 48 hours", its effective time, a ruler of 48 hours that fills as time passes, and Cancel change. The rule in force SHALL stay above it, and a higher cap SHALL show as a dashed part after the post. At its effective time, the change SHALL be the rule in force in the list and in the form, also while the list is open, and Cancel change SHALL remove it no more. A mark SHALL move only after a selection, an edit, a saved change, or its effective time, and not when a screen opens. The form of a rule SHALL show the ruler and SHALL state that a looser rule, a pause, or a delete applies after 48 hours, also before an edit, so that the switch Paused does not move away from the finger. After an edit, a stricter change stays at the start and applies at once; a less strict change moves to the end of the 48 hours. The same amount in another form SHALL NOT be an edit. While a change of the rule is pending and there is no edit, the ruler SHALL show this change and its effective time. A delete SHALL ask for a confirmation that states the 48 hours. The form of a new rule SHALL state that a looser rule, a pause, or a delete applies after 48 hours. A stricter commitment change SHALL apply at once and a less strict change, pause, or delete SHALL apply after 48 hours unless cancelled. A challenge status SHALL be Over before Unknown before On track and SHALL create no money.

#### Scenario: Raised cap
- **WHEN** a weekly cap of 100.00 is raised to 150.00 on 2026-10-13 at 14:00
- **THEN** 100.00 stays in force until 2026-10-15 at 14:00 unless the change is cancelled

#### Scenario: Raise a cap that is over
- **WHEN** 40.00 of a cap of 30.00 is spent and the person raises the cap to 60.00
- **THEN** the form shows the ruler with the change at the end of the 48 hours
- **AND** the list still shows over by 10.00 and shows 48 hours before the change
- **AND** Cancel change removes the pending change and keeps the cap of 30.00
- Test: `NativeWaitCommitmentTests.testRaisedCapStaysOverUntilTheDelayEndsAndCanBeCancelled`

#### Scenario: A purchase waits under a rule
- **WHEN** a rule asks for a wait at or above 200.00 and open waits of 200.00, 900.00 and 199.99 exist
- **THEN** the rule has the waits of 200.00 and 900.00, the first to end first
- Test: `NativeCommitmentProgressTests.waiting`

### Requirement: Native Wallet capture review
A Wallet payment from the Shortcuts action SHALL be a draft that is in no total. A repeat of the same payment SHALL be one draft. A confirmation SHALL add one expense through the entry path; a rejection SHALL change no record.

#### Scenario: Repeated trigger
- **WHEN** the same payment of 42.80 EUR at one merchant arrives twice in one minute
- **THEN** the book holds one pending draft

### Requirement: Native purchase check
The native purchase check SHALL first give one answer, directly above Buy now, Wait, and Skip: the budget left after the purchase, the amount over the budget, or the daily allowance after it; with none of these it SHALL name the one missing input, such as a category or a budget. Below the decisions it SHALL show only the details that have a value: the envelope after, the daily allowance after, work hours, the goal delay, the saving time, similar purchases in 90 days, and the yearly cost of a repeat. The number pad of the price SHALL have a Done key. With no hourly rate, the Time line SHALL link to the hourly rate page. It SHALL store nothing; Buy now, Wait, and Skip SHALL have equal weight, and Wait SHALL NOT be offered below the first tier. When one of their labels does not fit in a third of the row, the three SHALL stack, and no label SHALL be cut. With hidden amounts, the answer SHALL not tell whether the price fits.

#### Scenario: A price with no category
- **WHEN** a person checks a price of 1,200.00 and selects no category
- **THEN** the answer is one sentence that asks for a category, and no detail line says Not available

#### Scenario: Over the envelope
- **WHEN** the Shopping envelope has 50.00 left and the pay basis is 18.00 an hour
- **THEN** a check of 90.00 shows over by 40.00 and 5 hours

### Requirement: Native pay in parts
Pay in parts SHALL split the price, the fees, and the interest into monthly payments with the remainder in the last payment, and SHALL show the totals only when fees and interest each have a value.

#### Scenario: Four parts with fees
- **WHEN** 600.00 is paid in four monthly parts from 5 Nov with 24.00 fees and 0.00 interest
- **THEN** each payment is 156.00, the total paid is 624.00, and the extra cost is 24.00

### Requirement: Native purchase refund and goal move
Recording a refund SHALL add a separate refund record up to the purchase amount and mark the review refunded. Move to goal SHALL use the goal funding review and keep moved funding apart from the not-spent estimate.

#### Scenario: Refund above the purchase
- **WHEN** a refund of 120.01 is recorded for a 120.00 purchase
- **THEN** it is refused and no record changes

### Requirement: Native purchase reminders and data
Review days and return windows SHALL schedule system reminders with generic text when permission exists. The purchase decisions SHALL be in data export, and restore SHALL remap their references to the restored identities.

#### Scenario: Restored review
- **WHEN** a book with a review of one record is restored to a new space
- **THEN** the review refers to the restored record and a review of a record that was not restored is dropped

### Requirement: Budget envelopes

An expense-limit budget SHALL be able to hold category envelopes. Each envelope SHALL have one category and a limit, and the budget limit SHALL equal the sum of the envelope limits. A budget with envelopes SHALL count only the spending of its envelope categories. A rule without financial effect is not an envelope: its limit, its category and the moves that name it MUST NOT count in the envelope total, the category check or an envelope capacity.

#### Scenario: Envelope total

- **WHEN** a budget has Groceries 250.00, Eating out 120.00, and Transport 30.00
- **THEN** its limit is 400.00 and its spending is the spending of those three categories

#### Scenario: Trashed envelope rule

- **WHEN** that budget also holds a trashed rule for Transport with the limit 50.00
- **THEN** the budget is valid with the limit 400.00, and the trashed rule has no capacity

### Requirement: Cover overspend

Cover SHALL move limit from a donor envelope to an overspent envelope for one period only. The amount SHALL be positive and not above the donor's remaining capacity. The preview SHALL show both capacities before and after and the unchanged total. Ledger records and account balances SHALL NOT change, and a failed save SHALL keep the input for retry.

#### Scenario: Move 5.00

- **WHEN** Groceries has 6.90 left and the person covers Eating out with 5.00
- **THEN** the period capacities become Groceries 245.00 and Eating out 125.00 and the total stays 400.00

### Requirement: Budget allocation warnings

The budget editor SHALL show warnings that never block Save: limits above the period income or no income, limits above eligible cash, an envelope limit below its spending, and spending categories without an envelope. It SHALL show "No warnings." when none apply.

#### Scenario: Envelope below spending

- **WHEN** the Eating out limit is 120.00 and 168.40 is spent
- **THEN** the Check group says that Eating out is already over and Save stays available

### Requirement: Remove budget or envelope with Undo

Remove budget and Remove envelope SHALL ask first. After a saved change or a removal, Planning SHALL show a notice with Undo that restores the earlier budget. Undo SHALL refuse when the budget changed after the write, and a cash budget SHALL NOT be removed while it holds reserved cash.

#### Scenario: Undo a removal

- **WHEN** the person removes a budget and selects Undo
- **THEN** the budget returns with its envelopes, limits, and limit moves

#### Scenario: Undo after a newer change

- **WHEN** the budget changed after the removal or save
- **THEN** Undo changes nothing and reports that the review changed

### Requirement: Native wait commitment days
A wait commitment SHALL hold its own days from 1 to 365. The wait for a price SHALL be the larger of its tier and the days of each active wait rule that the price meets. A rule whose days are more than the tier and more than each rule that is met SHALL make the wait unavailable and name the rate when it has no rate. A shorter wait SHALL be less strict and SHALL apply after 48 hours; a longer wait SHALL be stricter and SHALL apply at once.

#### Scenario: A rule raises the tier
- **WHEN** "Wait 14 days at or above 200.00" is active and a check is 240.00
- **THEN** the wait is 14 days, the check shows "Your rule: wait 14 days at or above 200.00", and it offers "Wait 14 days"

#### Scenario: The tier stays longer
- **WHEN** "Wait 14 days at or above 200.00" is active and a check is 600.00
- **THEN** the wait is the 30-day tier and the check shows no rule line

#### Scenario: A rule that can change the wait has no rate
- **WHEN** "Wait 14 days at or above 200.00 GBP" is active, a check is 240.00 EUR, and no EUR to GBP rate exists
- **THEN** the wait is not offered and the line names the rate

#### Scenario: A rule that cannot change the wait has no rate
- **WHEN** "Wait 3 days at or above 200.00 GBP" is active, a check is 240.00 EUR, and no EUR to GBP rate exists
- **THEN** the wait is the 7-day tier

#### Scenario: A lower threshold with a shorter wait
- **WHEN** the user changes "Wait 14 days at or above 200.00" to "Wait 7 days at or above 150.00"
- **THEN** the change applies after 48 hours

### Requirement: Native cap forecast crossing
The status of a category cap SHALL add the open planned payments of the category and its subcategories that are due in the cap period to the net spending up to today, and SHALL round the sum once. A cap within its limit SHALL show "Forecast over by" when that sum is above the limit. A planned payment with no rate SHALL make the forecast not available and name the rate.

#### Scenario: A planned payment crosses the cap
- **WHEN** a weekly Shopping cap is 100.00, 80.00 is spent, and a 30.00 Shopping payment is planned that week
- **THEN** the cap shows 20.00 left and "Forecast over by 10.00"

#### Scenario: The actual crossing wins
- **WHEN** 92.00 and 15.00 are spent against the cap of 100.00
- **THEN** the cap shows "Over by 7.00 (actual)" and no forecast line

### Requirement: Native challenge tag scope
A challenge scope SHALL hold categories, payees, and tags, and SHALL need one of them. A tag on a record or on a part SHALL count the whole part; a tag on a split SHALL count that split. A pending Wallet draft SHALL be in scope of a challenge with a category or a tag.

#### Scenario: A tag on one split
- **WHEN** a challenge for one tag allows 50.00 and the tag is on the 20.00 split of a 60.00 part
- **THEN** the status is On track with 30.00 left

### Requirement: Native purchase check allowance capacity
The daily allowance of a check and of a Wallet draft SHALL divide the exact remaining amount of the budget that covers the category by the days left in its period, today included, and SHALL round once. A price above that amount SHALL show 0.00 a day and the deficit.

#### Scenario: Before and after
- **WHEN** the budget has 620.00 left, 10 days remain, and the price is 90.00
- **THEN** the line shows 62.00 → 53.00 a day

### Requirement: Native purchase check action
The "Check a purchase" action SHALL take an item, a price, and a category, SHALL ask for a missing price and never use 0, SHALL open the check in the app, and SHALL answer with the budget and the allowance after the price. It SHALL write nothing; with hidden amounts the answer SHALL be generic.

#### Scenario: Over the budget
- **WHEN** the action runs for 90.00 EUR in Shopping with 50.00 left and 10 days left
- **THEN** the answer says 50.00 left, over by 40.00 after, and 0.00 a day short by 40.00
- **AND** the check in the app offers Buy now, Wait 1 day, and Skip

### Requirement: Native Wallet allowance preview and missing amount
A Wallet draft SHALL show the daily allowance after the payment next to its budget preview, and both SHALL change no total. A Wallet event with no positive amount SHALL save no draft and SHALL answer "Amount not available. Nothing was saved."

#### Scenario: Tap preview
- **WHEN** a 42.80 payment arrives with 100.00 left in the budget and 10 days left
- **THEN** the preview is 57.20 left and 5.72 a day, and the budget stays 100.00 until the draft is confirmed

### Requirement: Native stored purchase book checks
A stored purchase book SHALL be refused as damaged when a field group is stored in part, a desire is outside 1 to 5, a list repeats an item, or two waits, reviews, commitments, challenges, or drafts share an identity. The stored end of a wait SHALL be read back and SHALL NOT be calculated again. A save that failed SHALL stay shown until the next change saves.

#### Scenario: New time zone data
- **WHEN** a stored wait has an end that differs from the end that the current time zone data gives
- **THEN** the book loads and the wait keeps its stored end

#### Scenario: Two reviews of one record
- **WHEN** a stored book holds two reviews of one record with two return-by dates
- **THEN** the book is refused as a damaged archive

### Requirement: Native purchase follow-up marks
A record that got "Not this" SHALL NOT be a candidate of that wait again. A refund saved from the record page SHALL mark the review refunded. An open return window whose reminder day and hour have passed SHALL say so in the review list, and no late notification SHALL be sent.

#### Scenario: Reminder time passed
- **WHEN** a return-by date of 24 Oct is saved on 22 Oct at 09:00 or later
- **THEN** the return window shows "Reminder time passed" and no late notification is sent

### Requirement: Cash budget and Subscription native input completion preserves financial authority

The native Cash budget and Subscription editors SHALL expose one localized Done confirmation action only while their existing input focus is active. The whole native target SHALL be at least44 by44 points, enabled, hittable and show its complete label. Done SHALL clear only existing focus, dismiss the keyboard and disappear without saving, changing raw values or granting hidden-value access. These editors SHALL NOT contribute a keyboard toolbar host.

#### Scenario: Focus completion keeps the original financial journey

- **WHEN** a person finishes focused input in the selected editor
- **THEN** one native Done activation ends focus while the unfinished editor and exact raw input remain
- **AND** original inline/footer commands, labels, IDs, eligibility, single-dispatch authority, Cancel and failure states remain unchanged
- **AND** Cash budget Pause and Subscription failure feedback remain available under their original predicates
- **AND** existing hidden-value projections and typed-permission revocation remain unchanged
- **AND** the complete original financial/relaunch/recovery assertions and empty SDK runtime-warning array are required for qualification

#### Scenario: Inactive focus and retained failure

- **WHEN** input focus is inactive, a review is retained, or an outcome is failed or unknown
- **THEN** no input Done or keyboard toolbar is contributed without active focus
- **AND** the original financial Review, Save, Retry and cancellation restrictions remain authoritative without a new dispatch or discarded intent
- **AND** complete native labels and targets must remain usable without a font cap or warning waiver

#### Scenario: Existing complete journeys explicitly qualify Done

- **WHEN** the original Cash budget or Subscription journey has real focused category, name or amount input before its original Save or Review
- **THEN** it captures the original Done bar and synthetic foreground window, checks one complete Done label and a clear enabled44-by44 target, and activates Done exactly once
- **AND** the keyboard and input Done disappear while the exact raw field value and unfinished editor remain, without a review or saved acknowledgement
- **AND** the complete original financial, failure and relaunch assertions continue without a timeout, route, injection or oracle change
- **AND** this added coverage does not convert the earlier journey pass into observed Done geometry or a new red result

### Requirement: Durable native expense-limit budgets

The native application SHALL create and correct expense-limit budgets through
the same atomic, scoped financial command and receipt boundary as accepted
ledger records. Each budget SHALL retain its exact currency, limit, original
anchor, daily/weekly/monthly/yearly interval, explicit bounded planning horizon
and none/positive-only/signed rollover with optional positive cap. Period
identities and generated non-overlapping date ranges SHALL survive restart.

#### Scenario: Anchored custom budget survives restart
- **WHEN** a user creates a two-week EUR 150 expense limit from an explicit anchor through an explicit horizon with signed rollover
- **THEN** restart restores the same budget, cycle, currency, anchor, period identities and rollover policy
- **AND** accepted expense EUR 100 and refund EUR 20 produce spending EUR 80 and remaining EUR 70 in their period without any planning cash movement

#### Scenario: Visible current budget source
- **WHEN** a user opens a saved budget in Planning
- **THEN** its cycle, original currency, dates, limit, carry and source-backed spending can be reviewed and edited
- **AND** hidden presentation does not disclose accepted monetary values through text or accessibility labels

### Requirement: Expense-limit budget correction and calculation

Editing SHALL retain the budget identity and unchanged period identities; stale
revisions and save failures SHALL preserve the accepted budget and entered
values. Calculations SHALL use Core BudgetEngine and ledger records from one
accepted store generation. An expense limit SHALL NOT be presented as available
cash or assigned funding.

#### Scenario: Correct budget and recover receipt
- **WHEN** a user corrects the limit on a retained budget and acknowledgement is interrupted after the atomic save
- **THEN** restart and identical retry return the original result without another budget or period
- **AND** unchanged periods keep their identities and changing the same operation payload conflicts

#### Scenario: Failed or stale budget correction
- **WHEN** storage fails, a foreign scope is selected, a period overlaps, or the expected budget or store revision is stale
- **THEN** no accepted subset changes and the draft remains available for review
- **AND** missing conversion evidence remains a calculation gap rather than complete zero

### Requirement: Durable native savings goals and explicit cash assignment

The native application SHALL save and correct savings goals and shared funding
targets in the accepted financial snapshot. A goal SHALL reference one target
identity, retain explicit original currency and target money, and optionally
retain an amount-by-date deadline. Saving a goal SHALL NOT create a cash
movement or an inferred assignment.

#### Scenario: Goal and corrected target survive restart
- **WHEN** a user saves a EUR 300 goal and later corrects its target to EUR 400
- **THEN** relaunch restores the same goal and shared target identities and exact original currency
- **AND** the accepted account balance and ledger movements are unchanged

#### Scenario: Shared target identity is not copied
- **WHEN** two goal views refer to the same retained funding target
- **THEN** each reads the same assignment identity and the pool deducts it once
- **AND** a target correction retains that identity and its assignments

### Requirement: Explicit cash assignment to savings goals

The user SHALL review and explicitly accept a cash-backed assignment from the
unassigned pool or an eligible active owned account unit. Assignment SHALL use
Core funding acceptance with the current store, principal, access and ledger
generation. Failed, stale or unbacked assignments SHALL preserve the accepted
snapshot and review; replay SHALL return the original receipt without duplicate
assignment.

#### Scenario: Explicit received-cash assignment produces goal progress
- **WHEN** eligible accepted cash is EUR 500 and a user explicitly reviews and assigns EUR 100 to a EUR 300 goal
- **THEN** relaunch reports EUR 100 funded, EUR 200 needed and EUR 400 unassigned through the Core engines
- **AND** no cash movement is created and an identical lost-acknowledgement replay restores the original receipt and one allocation

#### Scenario: Assignment authority and backing are current
- **WHEN** the store, principal, access revision, ledger generation or reviewed source is stale, storage fails, or an assignment exceeds its current received-cash backing
- **THEN** no accepted subset changes and the original review remains available
- **AND** credit and investment accounts are not eligible funding sources

#### Scenario: Received-cash review date remains current
- **WHEN** an assignment review captures the current local Gregorian financial day and explicit financial timezone, but its commit instant resolves to a different day in that zone
- **THEN** a new command requires fresh review instead of assigning against an old day's backing
- **AND** a retained accepted receipt still replays before date or authority freshness checks
- **AND** this bounded native flow uses the validated local timezone captured at review; it does not imply a persisted book financial-clock preference

### Requirement: Savings goal progress and hidden presentation

Goal detail SHALL calculate funded, needed and overfunded values from Core
GoalProgress and FundingEngine using one trusted accepted read. Hidden
presentation SHALL conceal retained monetary values and financial ratios in
visible and accessibility text.

#### Scenario: Goal progress and hidden values

- **WHEN** goal detail opens
- **THEN** funded, needed and overfunded values come from Core GoalProgress and FundingEngine using one trusted accepted read
- **AND** hidden presentation conceals retained monetary values and financial ratios in visible and accessibility text

### Requirement: Native category budgets reserve accepted cash across explicit periods

The native application SHALL create and correct a cash-assignment category
budget through the accepted ledger command boundary. The budget SHALL retain an
explicit original currency, anchored cycle and horizon, one current category
inclusion rule and one envelope funding target. Creation SHALL NOT seed category
records, assign cash, infer expected income, or create a cash movement.

#### Scenario: Explicit category budget and period funding survive restart
- **WHEN** accepted eligible cash is EUR 500, the user creates a named expense category and a cash budget with two anchored weekly periods, then assigns EUR 100 to each exact period
- **THEN** relaunch restores the category, target, budget, period and allocation identities in one scoped accepted snapshot
- **AND** each period has EUR 100 capacity and the unassigned pool is EUR 300
- **AND** cash movements and balances are unchanged by owner creation or assignment

#### Scenario: Cash-budget reviews retain current authority and exact inputs
- **WHEN** the accepted generation, store, principal, access revision, category, period, source, original component, financial day or timezone is stale, or storage fails
- **THEN** a new command rejects without an accepted subset and retains the review for correction
- **AND** an already accepted unchanged command replays before freshness checks
- **AND** hidden presentation conceals retained money and financial ratios while permitting newly typed digits only in the active amount field

### Requirement: Category budget category choice and periods

A user SHALL choose an existing active expense-compatible category or explicitly
create a named category in the same owner command. Cash-assignment periods SHALL
have no expense limit or rollover. Each reviewed assignment SHALL name one exact
retained period.

#### Scenario: Choose a category and fund a period

- **WHEN** a person creates a category budget and assigns cash
- **THEN** they choose an existing active expense-compatible category or explicitly create a named category in the same owner command
- **AND** its periods have no expense limit or rollover, and each reviewed assignment names one exact retained period

### Requirement: Category budget capacity comes from Core

Core BudgetEngine SHALL receive the same accepted FundingRun for that target and
calculate per-period assigned capacity, actual spending and outstanding
remaining funding. Native presentation SHALL distinguish known amounts,
incomplete inputs, exhausted capacity, global backing shortage and zero.

#### Scenario: A classified actual is linked to reserved funding once
- **WHEN** the user saves an EUR 30 expense with the current accepted category and explicitly reviews its accepted component against the first period's allocation
- **THEN** a separate reviewed consumed use reduces that allocation's outstanding money once, and the first period reports EUR 30 spending and EUR 70 remaining through Core
- **AND** the second period retains EUR 100 and the original EUR currency is unchanged
- **AND** replay, duplicate coverage, wrong category, wrong period, an inactive component and changed original payload cannot consume the actual twice

#### Scenario: Multi-period shortage has a real recovery command
- **WHEN** accepted accounting correction lowers current eligible cash below the outstanding reservations across the two periods
- **THEN** the accounting correction remains accepted and the current funding view shows the exact backing shortage and period reservations instead of inventing credit or available income
- **WHEN** the user explicitly reviews and releases unused money from a retained allocation
- **THEN** Core funding acceptance permits the release only when it does not worsen shortage or account-source capacity, and a partial release may leave a visible remaining shortage
- **AND** no allocation is silently moved, repriced or removed, and relaunch retains the release and one receipt

### Requirement: Native planning inputs and reviewed-command references survive interruption
The native application SHALL retain scoped typed planning drafts in a local draft repository. Budget, cash-budget, goal, assignment and funding-use drafts SHALL preserve incomplete raw text, explicit currencies and entity choices, civil dates, cycle and rollover choices, input locale, original owner snapshots, and original operation identities. Draft persistence SHALL use a required revision comparison. Drafts SHALL not grant execution authority or contain a second accepted-command journal.

#### Scenario: Incomplete planning inputs can be paused and reopened
- **WHEN** a user pauses an incomplete planning form with an unselected currency and raw amount text such as `12,`
- **THEN** reopening the local store restores the exact input text, original input locale, owner and operation identities, and explicit unselected choice
- **AND** no accepted financial record, allocation or funding use is created by draft persistence

#### Scenario: A prepared pointer refers to one immutable common review
- **WHEN** a planning form prepares an exact command
- **THEN** the application first retains and reads back that command through the common reviewed-command boundary without dispatch
- **AND** only after that result does it retain the matching operation identity and payload digest in the raw draft
- **AND** retry or relaunch resolves that exact common review or an exact active accepted receipt, instead of rebuilding a changed payload under the retained identity

#### Scenario: Draft write failure and stale editors retain the accepted prior draft
- **WHEN** draft storage denies saving or a second editor writes from a stale draft revision
- **THEN** the previously accepted complete draft remains unchanged and the current editor keeps its unsaved inputs
- **AND** a future draft revision or foreign scope is rejected without an accepted subset or financial dispatch

#### Scenario: The first draft write fails
- **WHEN** the first write of a new planning draft fails and the person continues in the form
- **THEN** the form keeps the latest input, and Save draft and the review of the command each try the first write again before they continue
- **AND** the form shows the storage failure only while that write still fails

#### Scenario: Discard does not erase an unresolved financial outcome
- **WHEN** a user discards an unprepared raw draft
- **THEN** the local draft is removed without a financial command
- **WHEN** the draft refers to a retained common review
- **THEN** abandonment requires the exact review and a current authoritative receipt check
- **AND** a known accepted receipt remains accepted, and an unresolved outcome cannot silently become a discarded or changed command
- **WHEN** the draft refers to a common review that is no longer retained
- **THEN** the discard runs the authoritative receipt check under the store lock with the operation identity and payload digest of the draft
- **AND** a command with no accepted receipt gets a durable cancellation, so it can never run, and only then is the draft removed
- **AND** an accepted receipt keeps the draft as saved, and a check that cannot run keeps the draft and its unresolved state

#### Scenario: Old review context cannot authorize a new owner scope
- **WHEN** the store, principal, access revision or book scope changes after a planning draft is retained
- **THEN** the draft remains input provenance and cannot execute in the new context
- **AND** explicit fresh review uses the current trusted read and a new operation identity

### Requirement: Repeating payment on an archived account
A repeating payment or a planned payment whose account is archived SHALL stay editable on that account. The form of an edit SHALL offer the account of the rule besides the active accounts, and SHALL mark it as archived. The form of a new repeating payment SHALL offer active accounts only.

#### Scenario: Edit of a rule on an archived account
- **WHEN** the person archives the account of a repeating payment and then changes the amount of that payment
- **THEN** the account row shows the archived account with its mark
- **AND** the save keeps the rule on that account

#### Scenario: New rule
- **WHEN** the person opens the form of a new repeating payment
- **THEN** the account row offers no archived account

### Requirement: Repeating and planned income
A repeating payment SHALL have one direction: a payment or an income. The person SHALL choose the direction in the form of a new rule, and the direction of a saved rule MUST NOT change. A record that confirms an income SHALL be an income record that adds to the account of the rule, and only an income record can link to a planned income. The category of an income rule SHALL accept income. Expected income stays a plan until the person confirms it.

Each total of planned payments SHALL leave out planned income: the day, month, and Overview totals, the budget pace, the category cap forecast, the runway bars, the widgets, the due reminders, and the planned payments that the assistant reads. The calendar SHALL show the planned income of a day or a month beside its payments with a plus sign, and SHALL NOT subtract one from the other. An import SHALL propose a repeating income for an income row with a known repeat word.

#### Scenario: Confirm a salary
- **WHEN** the person confirms a planned income of 2000.00 EUR on its due date
- **THEN** the book has one income record of 2000.00 EUR on that date and the account balance is 2000.00 EUR higher

#### Scenario: Rent and salary on one day
- **WHEN** a payment of 900.50 EUR and an income of 2000.00 EUR are planned for the same day
- **THEN** the day shows 900.50 EUR of payments and +2000.00 EUR of income

#### Scenario: Income and the category cap
- **WHEN** a category with a cap has a planned income in the period
- **THEN** the cap forecast shows no planned spending for it

#### Scenario: Change of direction
- **WHEN** a command changes a saved income rule to a payment
- **THEN** the command fails and the stored rule is unchanged

### Requirement: Planning reads future-linked coverage
A linked actual with a financial date after the cutoff SHALL leave the bill unpaid as of that cutoff. A forecast SHALL count the future payment once on the applicable date.

#### Scenario: Bill linked to a future payment
- **WHEN** a bill due on the fifth is linked to an actual on the fourteenth and read on the tenth
- **THEN** the bill is open at the cutoff and the period forecast includes the future charge once

### Requirement: Budget pace uses occurrence terms
The budget pace SHALL use the account and category of the terms which generated each payment.

#### Scenario: Category changes after a payment
- **WHEN** a payment is due before its rule changes category
- **THEN** the earlier payment stays in the earlier category for budget pace

### Requirement: Challenge summary and day coverage
A challenge SHALL use the same elapsed dates and unknown-day rules for its summary and calendar.

#### Scenario: Future expense and draft on a consumed date
- **WHEN** a challenge sees a future expense or an unreviewed draft on a consumed day
- **THEN** the future expense does not increase current spending and the draft does not make a consumed day unknown

### Requirement: Cap period changes across boundaries
The app SHALL treat an edit as less strict if it can increase permitted spending in any week or month, including weeks that cross a month boundary.

#### Scenario: Weekly 100 changes to monthly 60
- **WHEN** two portions of a week fall in different months
- **THEN** the monthly cap permits 120 in that week and the change waits 48 hours

### Requirement: Subscription year-to-date paid amount
The subscription page SHALL count accepted charges with an explicit link to the subscription and respect the financial date cutoff.

#### Scenario: Unrelated purchase from the same merchant
- **WHEN** a subscription and a one-off purchase share a merchant
- **THEN** the paid total includes the linked charge only

### Requirement: Undo of an approved occurrence

After a successful Approve of a planned occurrence, Planning SHALL show a notice with Undo. Undo SHALL delete the record that the approval created and SHALL return the occurrence to pending, in one command or not at all. Undo SHALL apply only while the record and the plan have the revisions that the approval saved.

#### Scenario: Undo an approval

- **WHEN** the person approves a due payment of EUR 40 and selects Undo in the notice
- **THEN** the record of EUR 40 is no longer in the ledger and the account balance equals its value before the approval
- **AND** the occurrence shows as pending with the same due date and amount

#### Scenario: Undo after a newer change

- **WHEN** the person edits the created record, or the plan changes, and then selects Undo
- **THEN** Undo changes nothing and reports that the payment changed

#### Scenario: Failed undo

- **WHEN** the undo command fails to save
- **THEN** the record and the approved occurrence stay as they were, and the notice reports the failure

#### Scenario: Notice surface and content

- **WHEN** the notice shows after an approval
- **THEN** it uses the same floating Liquid Glass surface as the record undo banner, with a message, Undo, and Close
- **AND** VoiceOver announces the message once

#### Scenario: Hidden mode

- **WHEN** hidden mode is on and the notice shows
- **THEN** the message contains no amount

### Requirement: Deposit settlement evidence
A plan SHALL accept a deposit return only against an eligible incoming component and cap total linked amounts at its actual value. Retention requires an eligible reclassification.

#### Scenario: Deposit settlement evidence
- **WHEN** a user selects the original expense as a refund
- **THEN** the link is refused

### Requirement: Plan figures at a cutoff
Stage payments and open deposits SHALL use effective component links at the calculation cutoff and disclose missing conversion rates.

#### Scenario: Plan figures at a cutoff
- **WHEN** a deposit payment occurs after the cutoff
- **THEN** paid and exposed amounts exclude it

#### Scenario: A plan has a reserve in a different currency
- **WHEN** a plan has 300 EUR assigned and an estimate of 500 USD without an exchange rate
- **THEN** the portfolio is partial and the plan has no assigned, excess or shortage figure in USD
- **AND** the person can release the original EUR reserve, including when they cancel the plan
- **AND** the released allocation no longer needs a rate

### Requirement: Future opening in a forecast
A forecast SHALL apply a known future opening at the start of its day and include subsequent movements exactly once.

#### Scenario: Future opening in a forecast
- **WHEN** an account opens tomorrow at 100 with a payment of 10
- **THEN** the forecast ends at 90

### Requirement: Goal input completion preserves the financial editor
Goal and Goal cash-assignment input SHALL provide one native Done action while an input is focused. Done SHALL end editing without saving or changing raw input. Existing Save, Cancel, Pause, privacy, parsing, failure/retry and draft authority SHALL remain unchanged, and qualification SHALL reject every native runtime warning.

#### Scenario: Original ordinary financial journey
- **WHEN** a user creates a EUR goal 300 and assigns 100 from the unassigned pool backed by cash 500
- **THEN** explicit Save and acknowledged completion remain required for both commands
- **AND** reopening the same goal shows funded 100, needed 200 and unassigned 400 while cash remains500
- **AND** the original native method and empty SDK runtime-warning array both pass

#### Scenario: Planning opens a complete Goal control before input qualification
- **WHEN** the Goal section is outside the realized largest-text Planning list
- **THEN** the fixture uses at most eight native scroll movements inside the observed clear root viewport
- **AND** it captures the original window and full AX before requiring one fully visible, hittable New goal control and sending one ordinary tap
- **AND** diagnostic observations record an unrealized control without resolving its absent identifier or frame
- **AND** an arrangement failure fails the method without claiming focused-input or rotation acceptance

#### Scenario: Largest text and retained focus across rotation
- **WHEN** the largest English interface has raw Target amount 300 or Amount to set aside 100 focused and rotates between portrait and landscape on phone or iPad
- **THEN** the same focused field, complete caption and raw value remain inside the actual clear viewport without a second field tap
- **AND** unique Done and Save each have complete 44-by44-point targets, fully within the navigation bar or clear viewport and separate from the field, caption, Cancel, Pause and actual keyboard/assistant
- **AND** one ordinary Done tap removes Done and the keyboard, retains the exact raw input and does not save

#### Scenario: Existing protected and failed input states
- **WHEN** amounts are hidden, input is incomplete or invalid, a prepared command is retryable or its outcome is unknown
- **THEN** the existing private raw-input projection, parser, Save eligibility and command retry/review behavior remain unchanged
- **AND** Done has no persistence or command authority

#### Scenario: Native input reflow completes before the original picker or selection action
- **WHEN** Goal funding, target correction or LightGoal creation finishes typing its name, or Goal/Overview correction focuses its original target amount
- **THEN** the fixture waits within the existing ten-second bound for one actual keyboard and stable consecutive frames of the unique Goal Form, original field and intended control
- **AND** one public typed snapshot supplies each observation's global/scoped uniqueness, common Window/Form/navigation ownership, exact raw value, enabled state and geometry, with one fresh live hittability read for each distinct native field/control owner; an identical field/control shares its typed read only after unique snapshot identifier, type and frame binding
- **AND** no earlier snapshot supplies current geometry; a snapshot error is retained, latched and explicitly fails that wait, with observed frames and last gate facts attached
- **AND** the same exact field value and complete enabled, hittable action remain inside that Form's visible native viewport before the original single currency tap or one-second long press
- **AND** currency selection uses the unique exact ISO label EUR in one current native option collection, identified by its Choose currency, EUR, GEL, RUB and USD Buttons in the same actual app window
- **AND** the global, window-owned and menu-owned exact EUR Button frames agree, and that enabled/hittable target is complete inside the visible menu/window intersection before its single activation
- **AND** no identifier/label fallback, second Currency activation or alternate option substitutes for that exact native choice
- **AND** correction preserves the original exact raw value `300.00` or `5,000.00` before its original long press
- **AND** the original Select All ten-second wait, single activation, exact financial values, saves and relaunch assertions remain unchanged
- **AND** unavailable or changing geometry fails without a repeated tap, extra page, sleep, timeout increase or acceptance credit

#### Scenario: Complete Goal action labels fit their own native targets

- **WHEN** the largest English Target amount300 or Amount to set aside 100 is observed in portrait or landscape
- **THEN** both exact unique Done and Save target screenshots are retained before any recognizer call, in addition to the original full native window and AX
- **AND** the unchanged native exact-text recognizer must find each complete unchanged label inside its own original target pixels, without hints, custom words or altered pixels
- **AND** clipped or overflowing text fails even if AX labels, frames, hittability and44-point target geometry pass
- **AND** every original focus, raw-input, no-save, financial/relaunch and timeout assertion remains required

#### Scenario: Native amount keyboard preserves completion access
- **WHEN** a Goal target or cash-assignment amount is focused on iPad
- **THEN** the native numbers-and-punctuation keyboard allows the same raw monetary input without autocorrection
- **AND** the complete focused field, caption, Done and Save remain reachable under the original actionability and rotation checks
- **AND** no modal numeric keypad dismissal is required before the original Done or Save action

#### Scenario: Largest creation keeps Currency above the focused footer
- **WHEN** the New goal form prepares its original Name focus before currency selection
- **THEN** the fixture requires the original complete Name/Currency pair before that single focus, with no keyboard, an exactly empty String Name value and the separate original Name placeholder, and permits at most four measured native Form drags
- **AND** a nil, non-String or nonempty Name value fails that precondition without a fallback or a comparison of the value to the placeholder
- **AND** it binds one actual Window, Form, New goal bar, footer container, Name field and Currency control, keeps the complete field/control visible, and for the largest-text profile aligns the Name cell border through the clear-body top using only its observed input padding
- **AND** missing, ambiguous, invalid or unarranged owners fail before the original tap, after retaining original window and AX evidence
- **AND** the existing capture records each named validity, completeness and readiness condition plus the original public Name value, value type, placeholder and enabled/hittable states, without changing any condition or action
- **AND** short complete action labels can use a horizontal native footer, with a vertical fallback for labels that need more width and unchanged fonts, styles,44-point targets and commands
- **AND** the globally unique exact-prefix footer belongs to the same identified Window as the unique Goal Form and navigation bar, with a complete frame inside the Window and Form body bounds; native sibling ownership does not require it to descend from the Form
- **AND** the field and control retain their unique Form ownership, and reflow readiness ends at the same-window native footer, input-assistant and keyboard boundaries, includes their frames in both stable observations, and rejects an occluded Currency even when it reports hittable
- **AND** one original Name focus, typing, Currency tap, exact EUR selection and ten-second wait remain required without a retry or keyboard dismissal

#### Scenario: Complete native Currency selection
- **WHEN** New goal shows its unselected or selected Currency at ordinary or largest text
- **THEN** the native selection control presents the complete Currency title and Choose currency or selected ISO code without an ellipsis or reduced font
- **AND** its actual native Button content has a minimum 44-by44-point target with a multiline label when needed
- **AND** one original activation opens the native Picker choices, preserving the existing optional binding, currency sections, all supported ISO options and selected checkmark
- **AND** the unique native.goal.currency control remains, all native options keep their canonical ISO labels and an existing goal keeps Currency disabled
- **AND** the original financial values, explicit saves, Name focus and reflow predicates remain unchanged

#### Scenario: Measured pre-focus drag consumption
- **WHEN** an original bounded Name arrangement drag moves its same native cell less than its requested travel
- **THEN** the next planned drag in the same direction compensates only the measured unconsumed travel, within the original half-viewport clamp and four-drag maximum
- **AND** each observation records requested and actual cell travel and loss, retaining unchanged Window/Form/bar/footer geometry and Name/Currency ownership and sizes under the existing immediate representable-edge comparison policy
- **AND** nonfinite travel, movement in the wrong direction or changed owners/geometry fail before another drag
- **AND** exact Name alignment, complete Name/Currency visibility, 44-point targets, no keyboard, empty Name and all original single actions and financial assertions remain required

#### Scenario: Compare unchanged native shapes by their representable edges
- **WHEN** the same Goal owners and shapes are compared after one original bounded drag
- **THEN** each host frame is equivalent only when the existing ShellFrameContainment policy contains each frame in the other
- **AND** current Name-cell and Currency shapes are compared after replacing only their current minY with their respective previous minY, keeping current horizontal position and size
- **AND** this policy accepts only an immediately adjacent representable shared edge, and rejects two adjacent neighbors,0.01point, one physical pixel and invalid geometry
- **AND** no epsilon, pixel rounding, raw-coordinate normalization or arbitrary tolerance is added
- **AND** original current raw frames, each host/shape comparison and actual travel are captured before any rejected comparison
- **AND** actual travel, its nonnegative direction check, all original validity/visibility/ownership predicates, the half-viewport clamp and four-drag bound remain unchanged

#### Scenario: Arrange the complete largest amount before its original focus
- **WHEN** the largest Goal funding journey prepares Target amount or Amount to set aside after the original currency or source selection
- **THEN** each arrangement observation uses one fresh public typed snapshot to bind unique current same-window Form, exact editor bar, exact-prefix footer, amount and its own cell caption
- **AND** all observed frames are finite, and the complete amount and caption must fit the actual Form/window intersection below the bar and above the footer and any present keyboard or input assistant
- **AND** the original field remains enabled and hittable, with its live input frame equivalent to the current snapshot only under the existing mutual ShellFrameContainment policy before readiness
- **AND** this comparison preserves exact identities, counts and same-snapshot owner agreement, accepts only the existing immediately adjacent representable edge, and adds no epsilon, rounding or broader tolerance
- **AND** the fixture retains current ownership/count/frame/readiness facts and original full window and AX before returning or failing
- **AND** each amount drag uses the current amount and own-caption frame union and the actual clear viewport to move toward its center, with travel bounded by half that viewport and direction set by the current coordinates; Target retains eight movements and Assignment receives only the remainder of its eight-total budget after actual source preparation
- **AND** the established 0.1-second press, slow drag and 0.1-second hold pattern is used, with derived endpoints and current keyboard/input-assistant frames retained in the existing facts
- **AND** both the realized union pan and the sole Assignment discovery pan use the midpoint of the strictly positive leading strip between the current clear viewport edge and the minimum current realized-cell leading edge
- **AND** the complete vertical pan segment stays inside the actual Form and clear viewport and outside every current realized cell; finite nonempty cells, a strict interior X and the unchanged vertical endpoints are required before any gesture
- **AND** missing or invalid cells, no clear leading strip or a segment that touches a realized cell fail without a gesture; current cells, lane bounds, endpoints and segment checks are retained without a guessed inset, epsilon or a claim about the prior event receiver
- **AND** missing targets grant no readiness; only the exact Assignment Form with zero amount, own-cell and own-caption counts may use one discovery drag within the same eight-gesture total
- **AND** that discovery requires one complete Currency-owned cell and one complete unique Money source caption in the exact source Button's own cell within the same current Form; both anchors fit the clear viewport, and the finite globally unique source Button retains exact identity, cell ownership and preceding order, intersects that viewport and may extend only below it
- **AND** the source-defined following amount row, positive unchanged application PID and unchanged same-window hosts remain required; partial source Button visibility permits only this discovery scroll and grants no activation or amount readiness
- **AND** discovery moves upward by at most half the actual clear viewport with both endpoints inside it; after that single discovery, only the realized amount/own-caption union pan is permitted
- **AND** missing, partial, ambiguous or disordered anchors, changed PID/hosts, invalid drag endpoints or zero travel fail without success, and no retap, forced focus, dismissal, deadline extension or changed financial assertion occurs before the original single amount tap and typing
- **AND** missing, ambiguous or invalid owners and snapshot errors fail without using an older tree as current evidence

#### Scenario: Prepare the exact Assignment source before its original activation
- **WHEN** the original funding journey reaches the source Picker before its single source and pool-option taps
- **THEN** one current snapshot binds the exact unique source Button, its own Cell, complete Money source caption and original Choose funding source value to one Assignment Form, native bar, footer and owning window
- **AND** finite whole Button/caption/value bounds must fit the clear viewport above the footer, with an enabled/hittable Button of at least44 points in each dimension and an equivalent current live frame before the original single tap
- **AND** the native source Picker declares a minimum44-point height and rectangular hit content on the actionable control; acceptance measures the exact Button bounds, and a taller surrounding Cell does not satisfy that Button criterion
- **AND** only a realized but clipped source may use one measured union-to-center pan through the existing clear leading Form lane; a still-clipped, disabled, ambiguous or invalid source fails without another pan or tap
- **AND** positive application PID and same-window host geometry stay unchanged across that one pan, the unchanged source shape moves in the measured requested direction, original AX/window and readiness facts are retained, and absent keyboard state remains required
- **AND** the actual zero or one source pan consumes the same Assignment eight-total movement budget, leaving at most eight minus that count for later amount preparation; Name and Target budgets and all financial assertions remain unchanged
- **AND** after the original single source tap the original exact pool Button must become uniquely enabled/hittable within the existing ten-second readiness bound and have one actual owning chooser window, matching scoped/global frames and complete finite bounds inside that window before its original single tap
- **AND** missing or ambiguous pool ownership, wrong role, invalid geometry or an unavailable chooser fails with original AX/window evidence; no guessed Menu role, label fallback, retap, sleep, retry or deadline extension is added

### Requirement: Goal mark on the goal detail

Goal detail SHALL show the funded share of a goal with complete progress as the goal mark in its large form: 24 threads that a lens gathers to one target point, in the palette tint, with the compact percent that the Overview tile shows for the same goal. Hidden presentation SHALL conceal the funded share and the reached state in the mark, in visible text, and in accessibility text.

#### Scenario: Goal below its target
- **WHEN** goal detail opens for a goal funded to EUR 1840 of EUR 2000
- **THEN** the mark shows 92 percent, the light stops 10 points or more before the target point and never shows more than the funded share, and the target point is an empty ring
- **AND** the mark is one accessibility element whose value is the spoken percent

#### Scenario: Reached goal on a later view
- **WHEN** goal detail opens for a goal that is funded to its target, or a rate change, a sync, or an import makes it reached
- **THEN** the light is on the whole way, the target point is full, and a check with the word for the reached state replaces the percent
- **AND** no film and no haptic play

#### Scenario: Hidden amounts on the goal detail
- **WHEN** Hide amounts is on
- **THEN** the mark shows no light and an empty target point for each funded share
- **AND** no visible text and no accessibility text states the percent or the reached state

#### Scenario: Incomplete progress
- **WHEN** the source inputs of the goal are incomplete
- **THEN** goal detail shows no mark

### Requirement: Goal reached moment

Goal detail SHALL play the moment "goal reached" one time when the goal was below its target as the funding surface opened and is at its target as that surface closes. The moment SHALL leave no film, no light on the edge of the card, and no other layer after its pass.

#### Scenario: Own funding reaches the target
- **GIVEN** goal detail shows a goal below its target
- **WHEN** the person assigns cash that reaches the target and closes the funding surface
- **THEN** goal detail scrolls to the goal card, the light goes the last part of the way to the target point, the check replaces the percent, and a success haptic plays
- **AND** one film pass of 1.5 seconds in the colors of the neutral light crosses the mark and the edge of the goal card from the target point

#### Scenario: Reduce Motion
- **WHEN** the same funding reaches the target with Reduce Motion on
- **THEN** the reached state shows at once with the haptic, and no film plays

#### Scenario: No film pass
- **WHEN** the same funding reaches the target with Dim Flashing Lights, Increase Contrast, Low Power Mode, or a serious thermal state
- **THEN** the light and the check move, and no film pass plays

#### Scenario: Funding that does not reach the target
- **WHEN** the person assigns cash and the goal stays below its target
- **THEN** the light moves to the new funded share and no moment plays

### Requirement: Wallet capture identity within a book
Wallet SHALL suppress repeated payments only within the same book scope.

#### Scenario: Wallet capture identity within a book
- **WHEN** two books receive the same card, merchant and amount within a minute
- **THEN** each book retains its payment

### Requirement: The main budget block shows the reserve
The main budget block of Planning SHALL show one mark for the budget period, the reserve: a bundle of 24 threads that is the limit, across the days of the period. The block SHALL NOT show the 14 pt spent bar or the compact pace chart. The budget detail SHALL keep its pace chart and each budget row SHALL keep its bar.

#### Scenario: The two marks are replaced
- **WHEN** Planning shows a main budget with today in its period
- **THEN** the block shows the reserve below its figure and its sentence
- **AND** the block shows no spent bar and no pace chart
- **AND** the budget detail still shows its pace chart

### Requirement: The lit threads of the reserve state the remaining amount
The count of lit threads at today SHALL be the remaining part of the limit in 24 parts, with one thread at least while an amount remains. Each thread SHALL have its light from the first day to the place where the cumulative spending passed its part. That place SHALL be on a curve that goes through the exact total at the end of each day and never goes back.

#### Scenario: A budget within its limit
- **WHEN** the budget has a limit of 400 EUR and 50 EUR spent
- **THEN** the reserve shows 21 lit threads that end at today
- **AND** no thread shows below the baseline

#### Scenario: A day with no spending
- **WHEN** a day of the period has no spending
- **THEN** no thread stops inside that day

### Requirement: The tracks of the reserve state the even pace
After its light a thread SHALL be a dim track to the day on which the even pace takes its part, and after that day the thread SHALL NOT be drawn. The even pace SHALL include each planned payment on its day. With no even pace, the tracks SHALL end on a straight line from the first day to the last day.

#### Scenario: A planned payment
- **WHEN** a planned payment of the budget is due on a day after today
- **THEN** the tracks that the payment takes end inside that day

#### Scenario: Spending slower than the even pace
- **WHEN** the spending is slower than the even pace
- **THEN** the lit threads at today stand above the tracks that go on after today

### Requirement: The reserve shows spending over the limit below the baseline
Spending over the limit SHALL show as threads below the baseline in the overspend color, on the same scale as the bundle, with one thread at least. Each of these threads SHALL start at the place where the cumulative spending passed its part and SHALL end at today. The reserve SHALL have room below the baseline only while such a thread shows.

#### Scenario: A budget over its limit
- **WHEN** the spending of the period is over the limit
- **THEN** no thread above the baseline has light at today
- **AND** one thread or more shows below the baseline in the overspend color

### Requirement: The reserve hides its amounts
With hidden amounts the reserve SHALL show only the tracks of the even pace, with no light, no exact curve, no overspend, and no day selection. Its spoken value SHALL state that amounts are hidden.

#### Scenario: Hidden amounts
- **WHEN** amounts are hidden
- **THEN** the reserve shows tracks only
- **AND** a tap on the reserve selects no day

### Requirement: The light of the Planning root follows the reserve
The Planning root SHALL give the state of its main budget to the light behind the page: deficit when the spending is over the limit, neutral when the spending is ahead of the even pace and within the limit, and surplus in each other state with a main budget. With no main budget the light SHALL be neutral.

#### Scenario: Ahead of the even pace
- **WHEN** the spending is within the limit and ahead of the even pace
- **THEN** the light of the Planning root is neutral and the lit threads have the tint

#### Scenario: Over the limit
- **WHEN** the spending is over the limit
- **THEN** the light of the Planning root is the deficit light

### Requirement: A person selects one day of the reserve
The reserve SHALL let a person select one day from the first day to today: with a tap on the day, with a press and a drag, and with the adjustable action of assistive technology. For a selected day the main figure SHALL show the amount that remained, or the amount over the limit, after that day, with its date. One line SHALL show the spending of that day, and the part of the mark after the day SHALL be dim. A drag that starts on the reserve with no press first SHALL scroll the page and SHALL select no day.

#### Scenario: A tap selects a day
- **WHEN** a person taps a day before today on the reserve
- **THEN** the main figure shows the amount that remained after that day with its date
- **AND** a second tap on the same day shows the values of today again

#### Scenario: A drag scrolls the page
- **WHEN** a person drags up from the reserve without a press first
- **THEN** Planning scrolls with the finger
- **AND** the main figure keeps the values of today

#### Scenario: The adjustable action
- **WHEN** assistive technology decrements the reserve
- **THEN** the selection moves to the day before

### Requirement: The reserve has a spoken value
The reserve SHALL be one accessibility element with a label and a spoken value. With no selection the value SHALL state the spending, the limit, and the date of today. With a selection the value SHALL state the date of the day, the cumulative spending, and the amount that remained or the amount over the limit.

#### Scenario: The value of a selected day
- **WHEN** a day is selected
- **THEN** the spoken value of the reserve starts with the date of that day

### Requirement: The reserve has one loop
The reserve SHALL have one loop: a light runs along each lit thread and along each thread below the baseline, with a speed from the spending against the even pace. Only the lights SHALL draw in the loop. The loop SHALL stop with Reduce Motion, off screen, with an inactive scene, in Low Power Mode, and in a serious thermal state. No other mark of the Planning root SHALL move in a loop.

#### Scenario: Reduce Motion
- **WHEN** Reduce Motion is on
- **THEN** no light runs on the reserve

### Requirement: The reserve moves on a change of its data
A change of the spending or of the limit SHALL move the reserve to its new state with the settle motion, and at once with Reduce Motion. When a save changes the budget from within the limit to over the limit, the part below the baseline SHALL grow one time with the ink bleed. While a sheet covers the root or the block is off screen, the growth SHALL wait, and it SHALL start after the block is visible again. Each other cause SHALL show the final state.

#### Scenario: A save puts the budget over its limit
- **WHEN** a person saves an expense in the entry sheet that puts the main budget over its limit
- **THEN** the part below the baseline shows no thread while the sheet covers Planning
- **AND** the part grows one time after the sheet closes

#### Scenario: A first view of a budget over its limit
- **WHEN** Planning opens with a main budget that is over its limit
- **THEN** the reserve shows the final state with no growth

### Requirement: The reserve follows the tilt and the scroll as a hero
A tilt SHALL change a lit thread of the reserve by 25 % at most, with the band of the hero kit, and SHALL NOT change a track. The main budget block SHALL use the hero hand-off when it leaves the top of the screen.

#### Scenario: Increase Contrast
- **WHEN** Increase Contrast is on
- **THEN** the reserve shows no band and no glow

### Requirement: Native budget and goal detail text meets the rendered contrast floor
Budget and goal detail owners SHALL project financial fact values with semantic primary text and explanatory footnote captions with the canonical generated secondary-label role. They SHALL preserve exact financial values and hidden variants. Light-mode ordinary text SHALL meet the current 4.5:1 contrast floor.

#### Scenario: Budget detail regular value and caption
- **WHEN** the accepted EUR150 expense-limit detail is opened in light appearance
- **THEN** its exact regular limit value and complete Expense limit caption pass the original native pixel measurements
- **AND** the actual form dates are captured before Save, retain the original full 365-day horizon, and match the saved detail dates exactly
- **AND** its accepted identity, dates, schedule, horizon, hidden projection and limit remain unchanged

#### Scenario: Budget financial facts retain their spoken purpose
- **WHEN** assistive technology reads a Budget detail fact
- **THEN** each currency, date, limit and period quantity is exposed together with its localized purpose
- **AND** visible text, exact amounts, period context and hidden projections remain unchanged
- **AND** the four enforced semantic audit types pass without filtering while the complete visible text pixel checks remain required

#### Scenario: Budget detail native hard edge in ordinary Dark appearance
- **WHEN** the same fresh accepted EUR150 expense-limit fixture is opened on iPhone or iPad after actual native Settings selects Dark
- **THEN** the original amount canvas must be observed as dark before review
- **AND** the exact limit, complete Expense limit caption and original period header remain clear under the unchanged bounded native geometry checks
- **AND** the complete system contrast audit retains every original finding and screenshot under the separate narrow conditional-adjudication requirement below; every noncandidate remains unhandled
- **AND** full original screenshots and hierarchy support visual review of the native hard edge, original values and pinned tab controls
- **AND** every admitted Dark leaf requires the same exact native value proof and own reported-label proof after the separately qualified polarity correction; ordinary Light/Dark evidence does not claim native Increase Contrast qualification
- **AND** the original native system appearance is restored

#### Scenario: Goal detail regular value and caption
- **WHEN** the accepted EUR300 target with funded EUR0 is opened in light appearance
- **THEN** the target, funded value and meaningful no-cash-assignment caption pass the original native contrast method
- **AND** the same accepted goal identity and Core progress remain in effect
- **AND** full-currency spoken accessibility text is checked separately from exact visible EUR300.00 and EUR0.00 original-pixel OCR and contrast; visual symbols are not required in the spoken label
- **AND** its original unfiltered native contrast audit and complete caption remain enforced

#### Scenario: Complete Budget text coverage clear of native chrome
- **WHEN** the accepted Budget detail is checked in light appearance
- **THEN** the expected period inventory is derived from the independently captured pre-Save creation dates and original monthly schedule, and a bounded native List traversal measures every accepted terms label and value, every original period header, and each period's Spending, Carried to the next period and Left label and exact amount
- **AND** each complete text leaf is inside the actual unobscured native content viewport, retains its exact accessible text and complete rendered OCR phrase, and meets 4.5:1 on its own actual glyph pixels
- **AND** every expected row is measured and the actual nonempty native List bottom is reached and stable after a further content drag
- **AND** every visible fact has unique period context from an actual preceding header, or from its exact ordered suffix before the next actually observed header when iOS virtualizes the preceding header; the complete current inventory, labels, values and order are validated before measurement
- **AND** missing, unexpected, empty, unreadable, context-free or incomplete content fails rather than reducing coverage

#### Scenario: Budget native chrome
- **WHEN** the accepted Budget detail is checked in light appearance
- **THEN** its native title, original Edit text and five native root labels in their actual system tab bar or top strip meet 4.5:1 on their separate exact glyph pixels at every actual traversal pose
- **AND** the original native Back control retains its Planning spoken label, remains visible and hittable, and its actual icon ink meets 4.5:1 at every actual traversal pose
- **AND** Edit and Back retain their original identities, native placement and actions
- **AND** Edit keeps its native button form and system glass with a semantic primary text label

#### Scenario: Native Back ink over a glass surface

- **WHEN** the original Back raster contains light glass shading beside its actual chevron
- **THEN** the complete unchanged native button raster remains the source of measured RGB values at the original 4.5:1 floor
- **AND** ink membership comes from the unique actual native image, resolved configuration and draw geometry at that pose, independently of screenshot colors
- **AND** every nonzero-alpha pixel, including antialiased caps, is inside the measured source with no clipping, component selection, erosion or fitted template
- **AND** contrast includes every original opaque RGB pixel with full image coverage, including a faint minority or one weak pixel, against every original opaque canvas pixel with mapped alpha zero that is an 8-connected neighbor of the full nonzero-alpha support in the physical pixel grid
- **AND** no winning color group, foreground eligibility threshold or minimum size for a weak part can remove that part from the measurement
- **AND** the result distinguishes complete image support and full-coverage contrast from an unsupported claim about the exact color of every antialiased edge pixel

#### Scenario: Native Back geometry is not qualified

- **WHEN** the actual image owner, draw transform, physical pixel phase, unclipped support or the complete nonempty neighboring canvas set cannot be established at the measured pose
- **THEN** Back pixel qualification fails rather than inferring a circle, selecting a dark component, fitting a replacement symbol or using a different pose
- **AND** missing full-coverage ink or fewer than twelve identical opaque source pixels within the full-coverage glyph set cannot supply contrast
- **AND** original screenshots, geometry, complete alpha support and worst source-color measurements are retained for inspection

#### Scenario: Explicit synthetic Simulator observation

- **WHEN** the installed DEBUG Simulator app and UI runner use an explicit fresh observation session and the same valid synthetic store UUID
- **THEN** a bounded request receives an atomic matching response from the installed app through a fixed owned nonsymlink output directory
- **AND** absent, duplicate, malformed, foreign, stale or path-escaping requests cannot enable observation or supply accepted evidence
- **AND** canonical sorted JSON rejects duplicate keys, nonregular requests cannot block the main actor, and an existing response entry including a dangling symlink cannot be overwritten as fresh evidence
- **AND** personal and demo stores, release builds and physical devices cannot enable this service
- **AND** the exchange changes no visible UI, accessibility tree, permissions, entitlements or network behavior
- **AND** a real round-trip test qualifies transport before public UIKit metadata is used to assess actual Back ownership, without qualifying image capture or alpha mapping

#### Scenario: Observe actual native glyph coverage before adoption

- **WHEN** the installed synthetic Simulator app receives an ordered nativeGlyph request for the independently observed whole Back and window extents
- **THEN** it verifies the actual unique Budget image-view context and records the public backing contents and draw geometry without changing the UI
- **AND** it returns a bounded complete transparent PNG observation with the actual drawHierarchy completion result and qualified false
- **AND** a failed, empty, opaque, clipped, unsupported, unstable or ambiguous observation cannot qualify image coverage or contrast, and no raw UIImage or layer-render fallback supplies evidence
- **AND** original same-pose screenshots and actual physical dimensions remain separate and unchanged for inspection before capture adoption
- **AND** all session operations use distinct ordered sequences1-65 with matching responses that the service never overwrites, and invalid current input never becomes a successful response

#### Scenario: Native ink varies across nearby source RGB colors

- **WHEN** complete native text has nearby dark RGB colors over a slightly varying light surface
- **THEN** foreground sampling groups eligible original pixels by eight-bit relative luminance instead of preferring one exact RGB bucket
- **AND** the selected group reports the lowest contrast among its unchanged original RGB colors
- **AND** at least twelve opaque source pixels have one identical actual core color, and conservative tie resolution is deterministic
- **AND** the original 4.5:1 floor rejects faint ink, including faint ink next to a smaller dark component, while absent or insufficient core pixels fail

#### Scenario: Glass symbol capture includes underlying content

- **WHEN** the original complete native Back raster includes gray scrolling content outside its glass surface
- **THEN** actual native image geometry identifies the complete chevron independently of those content colors
- **AND** the source remains unchanged and every full-coverage glyph pixel participates at 4.5:1, including faint ink beside a larger dark region
- **AND** a second matching Back image owner or incomplete geometry fails rather than selecting the largest component or inventing a child-image frame

#### Scenario: Covered accessibility nodes do not replace rendered evidence
- **WHEN** the system contrast auditor reports a Budget accessibility node whose retained capture contains native chrome instead of the reported content glyphs
- **THEN** that failed app-wide result remains in the diagnostic evidence and SHALL NOT be represented as passed
- **AND** Budget render acceptance requires the complete actual native pixel boundary above, not issue filtering or a sample of visible values
- **AND** element detection, hit region, sufficient element description and trait audits remain enforced without filtering at the initial and terminal detail poses

#### Scenario: Native Budget scroll-owner containment

- **WHEN** the Budget List uses a private native viewport host to prevent financial text underlapping navigation and tab chrome
- **THEN** the actual native scroll owner is contained by the unobscured safe area without fixed device dimensions, added spacing or hidden accessibility content
- **AND** the outer destination and its native container use the semantic grouped canvas, including the safe area behind native navigation and tabs, without replacing their system glass or button forms
- **AND** the same native rows, exact financial values, complete environment, Hide amounts, locale, Dynamic Type, scrolling, Edit and sheet behavior remain available
- **AND** actual bounds and the complete original Budget audit and traversal qualify the change; visual clipping alone does not qualify it

### Requirement: Budget date controls expose the selected financial day

The native Budget anchor and horizon DatePickers SHALL expose their localized purpose and complete currently selected financial day, including its year, through the accessibility API. The value SHALL come from the actual bound FinancialDate and follow the interface locale. The controls SHALL retain native calendar interaction and unchanged financial inputs, bindings and horizon.

#### Scenario: Read the selected Budget dates before Save

- **WHEN** the person opens the native Budget editor in English or Russian
- **THEN** Start date and Repeat until have localized accessible labels and complete selected-date values
- **AND** the pre-Save fixture reads the actual selected days without inferring them from the detail or current clock

#### Scenario: Complete rendered Budget date intervals

- **WHEN** the complete accepted Budget period interval is visible without native chrome covering it
- **THEN** its accessibility value retains the exact accepted start date, en dash and end date
- **AND** one complete OCR observation contains both exact dates once and in order, with only one visible range separator and no extra or truncated text
- **AND** the interval-specific OCR boundary accepts an ASCII hyphen or en dash only between those two complete dates
- **AND** both dates, the separator and the complete interval glyph crop each meet the original 4.5:1 text contrast floor
- **AND** monetary signs and the general complete-phrase OCR assertions retain their original exact behavior


#### Scenario: Observed continuous square native clip

- **WHEN** the stable actual clipping ancestor has the built-in continuous curve, square bounds, half-side radius and all four corner flags
- **THEN** complete-support inclusion uses the central half of its actual bounds, derived from the midpoint diamond of the named squircle profile
- **AND** this geometric inference is recorded separately from actual same-pose alpha/source observations and is not claimed as an exact GPU curve equation
- **AND** unknown curves, other continuous profiles, unsupported corner flags and clipped support fail rather than choosing or trimming favorable glyph pixels

### Requirement: Native Budget bottom edge separates financial text from pinned controls
The Budget detail SHALL use the native hard bottom scroll-edge effect to separate scrolling financial text from pinned bottom tab controls, while preserving the original values, labels, dates, rows, navigation and accessibility leaves.

#### Scenario: Budget rows pass beneath native tabs
- **WHEN** accepted Budget period rows scroll beneath the native bottom tab controls
- **THEN** the native hard edge prevents the observed financial glyph bleed through those controls
- **AND** the native List, tab bar and all original accessibility leaves remain intact
- **AND** the original Light full system contrast audit remains a separate qualification with every issue unhandled

#### Scenario: Native text sampling supports both ink polarities

- **WHEN** the test-only original-pixel text sampler receives opaque dark ink on a light canvas or light ink on a dark canvas
- **THEN** it uses the same symmetric relative-luminance contrast ratio, unchanged 4.5:1 floor and minimum twelve identical opaque core pixels
- **AND** all border RGB colors tied for the largest observed count remain possible canvases; their exact RGB colors cannot become foreground
- **AND** an original color separated by more than the existing 0.05 luminance distance from at least one possible canvas remains eligible, without selecting eligibility by the acceptance floor
- **AND** the dominant eight-bit luminance group reports its weakest original foreground/canvas pair across every possible canvas; equal-size groups choose the weakest actual ratio deterministically
- **AND** faint ink cannot be discarded because it is close to another possible canvas, and existing blank, translucent and insufficient-core inputs still fail
- **AND** this RGB-only reading qualifies a dominant eligible text core, not complete glyph membership; independently supplied complete native glyph support keeps its existing separate measurement boundary

### Requirement: Conditional adjudication of an occluded native Budget financial leaf

In the separate conditional Dark journey, the complete system contrast audit
SHALL run once and retain every original finding, associated element or nil,
full hierarchy and original pixels. This policy SHALL NOT handle any finding
from the original Light full-unfiltered journey. Under this financial-text
requirement, only a finite, nonempty financial metric label or value leaf wholly
occluded by the actual native bottom tab bar MAY be conditionally handled.

#### Scenario: A known unreported financial row occurs before an admitted row
- **WHEN** actual VoiceOver encounters another financial metric in the already identified period before an admitted row
- **THEN** only exact metric-label and expected-value speech may preserve that period through the unreported row
- **AND** current native observations must bind a unique canonical period, metric, header, row, label and value to the original fixture's expected numeric value, with the complete row and both leaves visible clear of native chrome
- **AND** the value step must recheck that same unique binding, expected text, window, viewport and tab bar
- **AND** the unreported row never counts as an admitted finding or verified proof and never bypasses any admitted leaf's own native VoiceOver, OCR or4.5:1 glyph proof
- **AND** unknown or mismatched speech, a wrong period, a duplicate, incomplete or lost binding invalidates the active period and pending row
- **AND** a visible or partial audit finding still remains ineligible for conditional handling

#### Scenario: Revalidation does not complete
- **WHEN** native speech, stable identity, complete visible geometry, supported VoiceOver access, exact OCR or the glyph floor cannot be proved for any admitted candidate
- **THEN** the whole test fails and retains the original issue and failed revalidation evidence
- **AND** the result is never described as the original all-issues-unhandled SDK audit passing

### Requirement: Admission identity of an occluded native Budget financial leaf

Admission SHALL require a unique retained period UUID, metric label/value
identity, exact associated leaf and native row/header ownership. It SHALL
additionally match the expected numeric value for that metric from the original
accepted fresh Budget fixture; hidden, unavailable, nil or unknown values SHALL
remain ineligible.

#### Scenario: An occluded financial label or value receives positive native revalidation
- **WHEN** an associated contrast finding exactly matches one identified financial metric label or value completely inside the native tab-bar frame
- **THEN** the handler may record that identity as a provisional candidate
- **AND** the test uses actual public VoiceOver from one already visible original header, with no later target tap or drag and at most forty forward steps
- **AND** actual period-header, metric-label and exact-value speech proves that same period and row
- **AND** the system reveals the complete same row, label and value clear of native chrome
- **AND** the unchanged NativeExactValuePixels exact-value OCR and polarity-qualified contrast algorithm always prove at least4.5:1 on the same visible value glyph
- **AND** the test additionally uses exact native label OCR and the polarity-qualified contrast algorithm to prove at least4.5:1 for every admitted label
- **AND** only completion of every admitted candidate qualifies this conditional boundary; handler admission alone never passes
- **AND** the original VoiceOver state is restored before returning to the caller and before app termination on success or failure

#### Scenario: Multiple reported leaves belong to one financial row
- **WHEN** separate label and value findings refer to the same retained period and metric
- **THEN** traversal may visit that canonical row once but each reported ID remains a separate admitted finding
- **AND** every admitted leaf's original identity and required glyph proof must be revalidated before any finding in that row is marked verified
- **AND** missing label proof, missing value proof or incomplete reported-ID coverage fails the whole test

### Requirement: Admission boundary of an occluded native Budget financial leaf

The separate owner-approved visible Edit requirement below is the only
additional boundary. The reported suffix SHALL select its own exact frame and
expected text. A metric label alone SHALL NOT establish financial eligibility.

#### Scenario: A finding is outside the narrow admission boundary
- **WHEN** a financial finding is visible, partially occluded, nil-associated, non-contrast, unidentified, ambiguous or mismatched to its retained financial row
- **THEN** it remains unhandled and the original SDK failure remains a failed test
- **AND** no accessibility leaf, native tab bar, color role, original glyph floor or issue is hidden or removed

### Requirement: Native glyph contrast measurement supports either foreground polarity

NativeExactValuePixels SHALL retain exact native OCR, unchanged original sRGB
RGBA, luminance, dominant eligible eight-bit foreground grouping,
the12-identical-opaque-pixel core requirement and ordinary-text4.5:1 floor. The
ratio SHALL be
(max(foreground,background)+0.05)/(min(foreground,background)+0.05). This
measurement correction SHALL NOT normalize failed native audits into success or
qualify full glyph membership.

#### Scenario: Existing ordinary Light readings remain unchanged
- **WHEN** the corrected helper measures the original retained Light Budget value, complete caption and date glyphs
- **THEN** original foreground candidate selection and measured ratios remain unchanged
- **AND** every original floor and failed-audit outcome remains enforced

### Requirement: Native glyph contrast canvas and ink selection

All border colors tied for maximum count SHALL remain possible canvases. The
measurement SHALL exclude their exact RGB from ink, retain ink separated by more
than0.05 from any possible canvas, and measure the dominant group's weakest
actual pair across all possible canvases with conservative deterministic ties.

#### Scenario: Synthetic opposite-polarity controls
- **WHEN** the native helper reads opaque sRGB black-on-white and white-on-black cores containing at least12 identical glyph pixels
- **THEN** both ratios equal21:1
- **AND** the same known low-contrast gray pair in both directions remains below4.5:1
- **AND** the synthetic controls are not installed-app or VoiceOver proof

### Requirement: Budget native audit cleanup survives test aborts
The Budget tests SHALL register appearance cleanup before changing the appearance. Native VoiceOver traversal SHALL both restore on ordinary scope exit before caller appearance restoration and register fallback cleanup before enabling VoiceOver. Repeated restoration SHALL retain the original state and SHALL NOT change it again after successful verification.

#### Scenario: Native audit stops before normal scope cleanup
- **WHEN** XCTest stops a Budget audit before its ordinary Swift cleanup runs
- **THEN** registered cleanup remains responsible for original VoiceOver and appearance restoration
- **AND** original cleanup failures remain test failures

### Requirement: Conditional proof for the visible Budget Edit on the approved profile

Only the ordinary-text English Dark Budget detail on the qualified 13-inch M5
iPad Simulator with iOS 27 MAY provisionally handle a contrast finding on its
unique enabled, hittable Button `native.budget.edit` with exact label `Edit`.
Its finite nonempty original issue frame SHALL exactly match the observed
Button, lie completely inside the app window and the actual Budget navigation
bar, and be clear of sibling controls.

#### Scenario: The exact reported native Edit receives complete positive proof
- **WHEN** the approved profile reports that exact identified visible Edit contrast finding
- **THEN** only that finding may become provisional; duplicate reports, nil elements, wrong identities or element types, other issue types and unsupported profiles remain unhandled
- **AND** every original financial finding completes its unchanged native VoiceOver, exact glyph and complete visible-row proof before any Edit mutation
- **AND** exact native OCR of the original reported Edit pixels and the unchanged polarity-qualified glyph algorithm prove at least 4.5:1
- **AND** a centered physical 44 by 44 point square lies inside the actual window and native navigation bar and clear of other controls
- **AND** each of its four distinct inner-corner taps opens the same native Budget editor; native Cancel and explicit discard return to the unchanged original facts and the unique original Budget row UUID each time
- **AND** a fresh public VoiceOver selection produces exactly normalized `Edit Button` speech after a distinct observed non-Edit anchor; actual native VO activation opens that same original editor without a direct-tap fallback
- **AND** the editor retains the original name, EUR currency, limit and complete schedule
- **AND** native input makes one known limit correction, Save acknowledges the exact corrected values, and process relaunch reopens the same unique original Budget UUID with the corrected limit and unchanged name, currency, schedule and dates
- **AND** every provisional ID needs complete proof and successful original VoiceOver restoration before appearance restoration; both lexical and registered cleanup remain required

#### Scenario: Physical or semantic proof is missing
- **WHEN** any inner corner misses, another control activates, the editor is premature or missing, speech is wrong or stale, the Budget changes, any original fact is missing, Save or persistence is not acknowledged, cleanup fails, or the original glyph floor fails
- **THEN** the whole test fails and retains the original SDK finding and failed proof
- **AND** AX height 36 alone is neither proof of a physical 44 point target nor proof of a production defect
- **AND** no style, font, native layout, original financial policy, timeout, runtime-warning gate or contrast floor is changed to pass
- **AND** any actual missed physical corner requires a separately reviewed production target correction, not weaker assertions

#### Scenario: The profile matches the retained 13-inch device
- **WHEN** the original visible Edit finding is evaluated on the ordinary English Dark iPad17,4 Simulator with iOS27, scale2 and actual window1032×1376
- **THEN** the exact profile may qualify only if every other unchanged admission and positive-proof condition also passes
- **AND** iPad17,2, an11-inch window, or any other model/window tuple remains unhandled

### Requirement: Visible Budget Edit proof keeps the original row and audit

The selected original Budget row SHALL be unique and bind its retained UUID,
title, original EUR150 limit and schedule before the detail opens. The complete
original audit SHALL run once and retain every issue, original hierarchy and
original pixels. All existing financial admission and revalidation requirements
remain unchanged.

#### Scenario: A finding is outside the separately approved visible Edit boundary
- **WHEN** the issue is visible on another control, partially visible, nil-associated, duplicated, unidentified, non-contrast, or outside ordinary English Dark M5/iOS27
- **THEN** it remains unhandled unless it independently meets the unchanged tab-occluded financial-text requirement
- **AND** a conditional result is never described as an all-issues-unhandled SDK pass or proof of a platform defect

### Requirement: Budget qualification follows actual native chrome and text leaves
Budget pixel qualification SHALL identify the unique Budget detail collection and navigation bar and measure all five original root labels in their actual native owner. It SHALL retain the existing pixel floors, complete financial inventory, audit types, traversal poses and movement limits. A missing TabBar alone SHALL NOT qualify an alternative owner.

#### Scenario: Native iPad top strip
- **WHEN** the native shell exposes its five root controls in a top strip with ToggleSideBar instead of a bottom TabBar
- **THEN** qualification identifies their actual common native owner and one terminal Button for each exact root identifier, without counting nested wrappers twice
- **AND** all five exact labels, their order, selected Planning state, enabled and hittable controls, whole-frame containment and each original glyph measurement remain required at every traversal pose
- **AND** the content viewport uses the actual detail, window and intersecting native chrome with the original inner margins

#### Scenario: Combined accessibility parents duplicate actual text leaves
- **WHEN** a native detail StaticText contains descendant StaticText elements
- **THEN** the audit-position predicate checks every terminal StaticText rather than checking its duplicate combined parent rectangle as another glyph
- **AND** the original simultaneous amount, caption and selected-heading requirements, ten-movement limit and complete SDK contrast audit remain unchanged
- **AND** every SDK finding and complete hierarchy remains retained under its original admission rules
