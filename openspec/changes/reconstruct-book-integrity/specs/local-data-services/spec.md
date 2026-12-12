## ADDED Requirements

### Requirement: Review-bound conflict decisions
A decision SHALL cover the reviewed book, access and affected versions. A difference outside the event list SHALL never be reported as equality. Repeated acceptance SHALL create at most one resolution.

#### Scenario: Two opening corrections
- **WHEN** the same opening is changed to 100 and 200 offline
- **THEN** review shows both amounts and the person can select either

#### Scenario: Stale or interrupted choice
- **WHEN** another correction follows the comparison
- **THEN** choosing the rejected version requires fresh review and retrying an already accepted decision after interruption leaves its revision unchanged

### Requirement: Scoped record delivery
The app SHALL require export permission in the selected book for record CSV and PDF delivery, isolate concurrent files and retain the meaning of classifications and fees.

#### Scenario: Shared book
- **WHEN** the person requests a record export
- **THEN** an owner can receive the selected output and an editor or viewer cannot

#### Scenario: Mixed spending
- **WHEN** the person exports a 60 and 40 split or a transfer with a fee
- **THEN** each part is identifiable and the principal is distinct from the fee
