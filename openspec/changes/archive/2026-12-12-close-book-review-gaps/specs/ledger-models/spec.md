## ADDED Requirements

### Requirement: Bind draft terms to the actual currency
A transfer draft SHALL retain the currency of its received amount. The app SHALL reject a stale quote even if the account unit keeps its ID.

#### Scenario: Currency changes while the draft is paused
- **WHEN** an unused destination changes currency before the transfer resumes
- **THEN** the person must enter new terms and can keep the source amount and fee

### Requirement: Scope the outcome of review cancellation
A receipt SHALL establish success only for a review in the same store and for the same owner.

#### Scenario: Matching command in another store
- **WHEN** the person discards a retained review from another store with a matching local receipt
- **THEN** only that review is discarded and the local receipt stays intact
