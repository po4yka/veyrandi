## ADDED Requirements

### Requirement: Deposit received interest validation
A deposit calculation input SHALL carry the ledger events that hold the received interest of its agreement. `DepositEngine.evaluate` MUST validate each received interest link of the agreement against these events before it returns a result. A link MUST name a component of a supplied event that is in the agreement space, has the interest purpose and has financial effect. The financial date of the event that holds the component MUST lie inside the deposit dates, from the opening date to the maturity date, both included. A link to a missing component MUST fail with a missing reference. A link to a component of another purpose or without financial effect MUST fail with an invalid value. A link to a component dated outside the deposit dates MUST fail with an out-of-range error. Received interest links MUST NOT change the scenario amounts.

#### Scenario: Interest inside the deposit dates
- **WHEN** the agreement links an active interest component whose event is dated between opening and maturity
- **THEN** the evaluation succeeds with the same amounts as without the link

#### Scenario: Interest outside the deposit dates
- **WHEN** the linked interest event is dated one day after maturity or one day before opening
- **THEN** the evaluation fails with an out-of-range error

#### Scenario: Link to the wrong component
- **WHEN** a link names a principal component, a trashed interest component or a component that no supplied event holds
- **THEN** the evaluation fails with an invalid value for the first two and a missing reference for the third

### Requirement: Deposit input capture
A deposit result SHALL capture every value that changes it: the opening and maturity dates, the principal, the close-early flag, each cash flow with its date and amount, the rate, interest kind, day count, user tax rate and early withdrawal terms of each term record, and each received interest event with its financial date and amounts. Two evaluations that differ in any of these values MUST NOT share captured inputs.

#### Scenario: Different values give different inputs
- **WHEN** two evaluations differ only in the opening date, the rate, the day count, a cash flow date, a cash flow amount, the close-early flag or the early withdrawal fee
- **THEN** their captured inputs differ
