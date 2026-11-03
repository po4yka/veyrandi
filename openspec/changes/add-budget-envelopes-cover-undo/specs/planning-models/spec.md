## ADDED Requirements

### Requirement: Budget envelopes

An expense-limit budget SHALL be able to hold category envelopes. Each envelope SHALL have one category and a limit, and the budget limit SHALL equal the sum of the envelope limits. A budget with envelopes SHALL count only the spending of its envelope categories.

#### Scenario: Envelope total

- **WHEN** a budget has Groceries 250.00, Eating out 120.00, and Transport 30.00
- **THEN** its limit is 400.00 and its spending is the spending of those three categories

### Requirement: Cover overspend

Cover SHALL move limit from a donor envelope to an overspent envelope for one period only. The amount SHALL be positive and not above the donor's remaining capacity. The preview SHALL show both capacities before and after and the unchanged total. Ledger records and account balances SHALL NOT change, and a failed save SHALL keep the input for retry.

#### Scenario: Move 5.00

- **WHEN** Groceries has 6.90 left and the person covers Eating out with 5.00
- **THEN** the period capacities become Groceries 245.00 and Eating out 125.00 and the total stays 400.00

### Requirement: Budget allocation warnings

The budget editor SHALL show warnings that never block Save: limits above the period income or no income, limits above eligible cash, an envelope limit below its spending, and spending categories without an envelope. It SHALL show "No warnings." when none apply.

#### Scenario: Envelope below spending

- **WHEN** the Eating out limit is 120.00 and 168.40 is spent
- **THEN** the Check group says that Eating out is already over and Save stays available

### Requirement: Remove budget or envelope with Undo

Remove budget and Remove envelope SHALL ask first. After a saved change or a removal, Planning SHALL show a notice with Undo that restores the earlier budget. Undo SHALL refuse when the budget changed after the write, and a cash budget SHALL NOT be removed while it holds reserved cash.

#### Scenario: Undo a removal

- **WHEN** the person removes a budget and selects Undo
- **THEN** the budget returns with its envelopes, limits, and limit moves

#### Scenario: Undo after a newer change

- **WHEN** the budget changed after the removal or save
- **THEN** Undo changes nothing and reports that the review changed
