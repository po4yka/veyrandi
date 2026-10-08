## ADDED Requirements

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
