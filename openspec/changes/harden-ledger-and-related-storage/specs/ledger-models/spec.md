## ADDED Requirements

### Requirement: Causal ledger edits and comparisons

The ledger SHALL accept a valid next revision across a backward clock change and allow a person to compare competing record values in either time order.

#### Scenario: Earlier time on the next revision

- **WHEN** the expected revision matches and the observed clock precedes the previous update
- **THEN** the event retains a nondecreasing update time and the journal retains the supplied command time

#### Scenario: Earlier competing edit

- **WHEN** the rejected edit predates the accepted edit
- **THEN** the conflict comparison supplies both versions

### Requirement: Gross activity and linked operations

The ledger SHALL include effective excluded records in gross period activity and exclude them from reports. A linked transfer SHALL commit both sides together. A refund allocation SHALL preserve exact coverage for each covered purchase.

#### Scenario: Excluded expense

- **WHEN** an effective expense is excluded from reports
- **THEN** gross activity retains its movement and the report omits it

#### Scenario: An incomplete pair

- **WHEN** either side of a linked transfer fails validation
- **THEN** neither book has a new transfer
