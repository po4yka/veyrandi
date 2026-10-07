## ADDED Requirements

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

### Requirement: Plan completion selection and lifecycle
Plan completion SHALL take the selected variant identifiers. It MUST ignore required costs of unselected variants and of variants without financial effect. It MUST ignore milestones without financial effect, so a trashed required milestone does not block completion. A selected variant without financial effect SHALL be rejected with an invalid-state error after the trashed-plan check.

#### Scenario: Required cost of an unselected alternative
- **WHEN** a required cost belongs to an alternative variant that is not selected
- **THEN** it is not in the missing fulfilment set and completion is not blocked by it

#### Scenario: Trashed required milestone
- **WHEN** a required milestone with status pending is trashed
- **THEN** it is not in the missing milestone set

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
