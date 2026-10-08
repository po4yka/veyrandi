## ADDED Requirements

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
Status SHALL count only effective coverage whose actual component dates are on or before the cutoff as paid. It SHALL still check every supplied coverage against the actual limits. An effective coverage whose actual date is missing MUST fail with a missing-reference error. A dispute SHALL be non-negative, in the obligation currency and not larger than the standing claim, which is due minus waived minus cancelled. A dispute is separate from settlement, so a paid or settled obligation MAY carry a dispute.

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
