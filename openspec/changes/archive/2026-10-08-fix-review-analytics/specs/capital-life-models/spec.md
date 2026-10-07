## ADDED Requirements

### Requirement: Same-day cash retention order
Cash retention SHALL process the effective movements of one financial day in a fixed order that does not depend on data-entry time: first every receipt movement of all events of that day, then every principal transfer of that day, then every spending movement of that day. Within one class the order SHALL be the recorded time, then the stable identifier bytes. A same-day receipt is available to a same-day spend with age zero. The result MUST be equal for any entry order of the same financial facts.

#### Scenario: Spend entered before income
- **WHEN** income 100 and expense 60 have the same financial day, the expense has the earlier recorded time, and the unit has an opening of 0 on an earlier day
- **THEN** the expense consumes the income lot with age 0 days
- **AND** the known consumed amount is 60, the unknown consumed amount is 0, the retained amount is 40 and there is no gap

#### Scenario: Entry order does not matter
- **WHEN** the same two events are recorded in the opposite order, or with equal recorded times
- **THEN** the summaries, consumed lots, deficits and gaps are equal to the first case

#### Scenario: Transfer between receipt and spend
- **WHEN** on one day unit A receives income 100, transfers 100 to unit B, and unit B spends 60
- **THEN** the spend on unit B consumes the income lot with age 0 days, whatever the recorded times are

### Requirement: Window-bound cash retention replay
Cash retention SHALL replay events up to the end of the requested window. The cutoff only bounds the window and the read freshness. Remaining lots, retained amounts, deficits and gaps SHALL describe the balance at the end of the window, and the result MUST retain the window. An opening dated after the window end is not applied and gives the gap "opening after window end".

#### Scenario: Window before the cutoff
- **WHEN** the window is January, the cutoff is in December, and a 30-unit expense is dated in November
- **THEN** the retained amount and the deficits are those at the end of January and do not include the November expense

### Requirement: Participating cash units
Cash retention SHALL replay a unit only when the unit and its account have financial effect and the account is a liquid funding account other than a credit account. A unit of a trashed record, or of an account that is not liquid funding such as a credit account, MUST add no queue, summary, deficit or gap. A movement of such a unit MUST NOT consume or receive a lot. A principal transfer to such a unit leaves the cash system, and a principal transfer from such a unit enters with unknown origin. An archived record keeps its financial effect.

#### Scenario: Credit account spending
- **WHEN** an expense of 40 is recorded on a credit account unit and the ledger has no other unit
- **THEN** the result has no summary, no deficit and no unmatched spending gap

#### Scenario: Trashed unit
- **WHEN** a unit is trashed
- **THEN** it adds no gap, queue or summary

#### Scenario: Archived event
- **WHEN** an archived income event and a trashed income event have the same amount
- **THEN** only the archived event creates a lot

### Requirement: Window-scoped cash retention gaps
Gaps about unknown origin SHALL describe the measured result only. The gap "unknown consumption origin" MUST be added only for a consumption inside the window with a spending purpose. Origin information of an opening, a receipt or a transfer stays typed in the lots and does not add its own gap. The gap "missing opening" MUST be added for a unit that has an eligible consumption, and for a participating unit without an opening anchor that ends the replay with a positive lot or a deficit, because its retained balance lacks the unknown opening balance. Open deficits, opening deficits, openings after the window end and unavailable transfer allocations are balance facts and SHALL stay as gaps whatever the window and purposes are.

#### Scenario: Known February window
- **WHEN** an opening of 100 is followed by a January receipt and a February spend that matches the receipt
- **THEN** the February window result has no gaps

#### Scenario: Unknown consumption outside the window
- **WHEN** an unknown-origin lot is consumed in January and the window is February
- **THEN** there is no gap for that January consumption

### Requirement: Unmatched spending amount
Cash retention SHALL keep spending that finds no lot separate from consumption of lots with unknown origin. A consumption without a matching lot SHALL have the origin unmatched spending, and every currency summary MUST show its eligible amount in a separate unmatched consumed quantity. Unknown consumed SHALL contain only lots with an unknown opening or an unknown receipt origin. The gap "unmatched consumption" with the movement identifier MUST remain when a later receipt clears the deficit.

#### Scenario: Deficit cleared by a later receipt
- **WHEN** a unit has no opening, a spend of 50 on January 3 and a receipt of 200 on January 10
- **THEN** the summary has unmatched consumed 50, unknown consumed 0, no deficit and retained 150
- **AND** the gaps include "unmatched consumption" for the spend movement

#### Scenario: Unknown opening
- **WHEN** an opening of 100 has unknown origin and 60 is spent
- **THEN** unknown consumed is 60 and unmatched consumed is 0

### Requirement: Reviewed transfer allocation
A principal transfer SHALL bridge lot ages automatically only when it has exactly one outgoing and one incoming movement in a currency group. A transfer with more than one outgoing or more than one incoming movement in a group MUST need a complete reviewed allocation, or its ages remain unknown with the gap "unavailable transfer origin allocation". With a complete reviewed allocation, each incoming movement SHALL receive its weight share of every lot taken from the outgoing movements, so the result MUST NOT depend on movement identifiers. A reviewed weight that no replayed transfer uses, because its event is trashed, after the window end or one-sided, MUST add the gap "unused transfer weight" with the movement identifier. A weight for a movement that is not a principal movement MUST still fail as invalid input.

#### Scenario: Two destinations
- **WHEN** one outgoing movement of 100 splits into two incoming movements of 50 and no weights are given
- **THEN** the consumed amounts from the destinations have unknown age and the gap "unavailable transfer origin allocation" is present
- **AND** the same transfer with a complete reviewed allocation has known ages and no such gap

#### Scenario: Unused weight
- **WHEN** a reviewed weight names a principal movement of a trashed transfer event
- **THEN** the result has the gap "unused transfer weight" for that movement

#### Scenario: Single leg
- **WHEN** a transfer has one outgoing and one incoming movement
- **THEN** ages bridge without a reviewed allocation

### Requirement: Cash retention purposes
A cash retention request SHALL contain at least one receipt purpose and at least one spending purpose, and MUST NOT contain transfer principal. A request with an empty purpose set MUST fail as an invalid value named "cash retention policy". A purpose MAY be in both sets, such as interest.

#### Scenario: Empty spending purposes
- **WHEN** a request is built with an empty spending purpose set
- **THEN** it fails as an invalid value named "cash retention policy"

#### Scenario: Empty receipt purposes
- **WHEN** a request is built with an empty receipt purpose set
- **THEN** it fails the same way
