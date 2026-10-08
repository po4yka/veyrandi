## MODIFIED Requirements

### Requirement: Account and accepted event integrity
The domain SHALL model accounts with independent currency units, editable day-start openings, optional classification, typed components and signed movements. Every movement of an event SHALL be nonzero, except the neutral movements of a retained deposit component. Validation SHALL reject wrong-scope or missing references, denomination mismatch, duplicate currency units and inconsistent split or transfer effects.

#### Scenario: Multiple currencies and meaningful movements
- **WHEN** one account has EUR and USD units and a zero opening
- **THEN** both units and the opening are valid
- **AND** an event with a zero movement on an expense, a duplicate unit or a mismatched movement denomination is rejected

### Requirement: Deposit component directions
A deposit exposure component SHALL have only outgoing movements. A deposit return component SHALL have only incoming movements. A retained deposit component reclassifies money that the deposit exposure already took from an account, so it SHALL be cash-neutral: it SHALL have at least one movement, and every movement SHALL have a zero amount on the account unit that held the deposit. A retained deposit with a nonzero movement, in either direction, MUST be rejected, so the retention cannot reduce a balance a second time. A retained deposit needs no accepted conversion basis, because it moves no money. The component amount of a retained deposit is the retained expense.

#### Scenario: Exposure, return and retention
- **WHEN** a 500 exposure leaves cash, a 300 return enters cash, and a 200 retention is recorded with a zero movement on the same unit
- **THEN** each event is accepted and the cash balance changes by -500 and then +300 only
- **AND** the retention leaves the balance of every unit unchanged

#### Scenario: Second cash outflow
- **WHEN** a retained deposit has a movement of -200 or +200
- **THEN** the event is rejected as an invalid retained deposit cash movement

#### Scenario: Zero movement on another purpose
- **WHEN** an expense, a fee, a deposit exposure or a deposit return has a zero movement
- **THEN** the event is rejected as an invalid zero money movement

### Requirement: Draft completeness by purpose and state
A draft SHALL be complete only when its purpose, account unit, dates and a positive amount at entry precision are present and the purpose names its own direction on one account: expense, fee and deposit exposure (outgoing), income, refund and deposit return (incoming), or retained deposit (neutral, no money moves). Transfer principal, asset principal, debt principal, interest and reconciliation SHALL fail completeness because one account unit and a positive amount cannot state their sides or sign. A draft in the ready-for-review or accepted state SHALL be complete. A draft in the invalid state SHALL name at least one issue.

#### Scenario: Purpose that needs two sides
- **WHEN** a complete-looking draft has the transfer principal purpose
- **THEN** the completeness check fails with an invalid value error
- **AND** the same draft with the expense purpose passes

#### Scenario: Incoherent draft state
- **WHEN** a draft with an empty candidate is built as ready for review or accepted, or as invalid with no issue
- **THEN** construction fails with an invalid value error
