## ADDED Requirements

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
