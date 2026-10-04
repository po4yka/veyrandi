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
