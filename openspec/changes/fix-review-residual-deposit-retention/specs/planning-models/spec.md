## ADDED Requirements

### Requirement: Cash-neutral deposit retention in plan actuals
Plan actual evaluation SHALL count the cash of a deposit once, at its deposit exposure. A retained deposit linked to a deposit cost with an active exposure SHALL add its share to consumed cost and MUST NOT add to gross paid cash. A deposit return SHALL add its share to refunded cash. Refundable exposure SHALL be the paid amount less the returned and retained settlements.

#### Scenario: Exposure, partial return and retention
- **WHEN** a deposit of 500 is paid, 300 is returned and 200 is retained, and each event is linked to the deposit cost with a matching settlement
- **THEN** gross paid is 500, refunded is 300, net cash paid is 200, consumed cost is 200 and refundable exposure is 0
- **AND** the ledger cash balance fell by 200 in total

### Requirement: Retained deposit is not a funding consumption
Funding use resolution SHALL accept a consumed funding use only for an outgoing actual component. A retained deposit moves no money, so it is not outgoing. A consumed funding use that names a retained deposit MUST fail with a missing reference error named "funding consumption actual". The funding that paid the deposit is consumed by the deposit exposure.

#### Scenario: Consumption of exposure and of retention
- **WHEN** a consumed funding use names a deposit exposure of 500
- **THEN** the use is effective
- **AND** a consumed funding use that names the retained deposit of 200 fails as a missing funding consumption actual

### Requirement: Retained deposit in account budgets
A budget SHALL count a retained deposit at its component amount as consumption, and SHALL select its accounts from the units named by its neutral movements.

#### Scenario: Account-restricted budget
- **WHEN** a budget selects one account and a retained deposit of 200 has a neutral movement on a unit of that account
- **THEN** the budget total includes 200
