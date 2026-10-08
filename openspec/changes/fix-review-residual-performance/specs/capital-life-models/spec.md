## ADDED Requirements

### Requirement: Bounded cost history evaluation

A cost history SHALL keep only lots with remaining quantity in its running and final inventory. A disposal SHALL reuse the unchanged value of every lot that it does not draw from, and only the weighted average policy MAY revalue an untouched lot. The history inventory SHALL NOT carry input revisions, because the calculation context captures every input record of the history. The disposal result of a trade MUST still list each lot that the trade closed, with remaining quantity zero. The cost of an evaluation SHALL grow with the trades and the open lots, not with every lot ever acquired, and results MUST NOT change for a lot that stays open.

#### Scenario: Closed lot leaves the history inventory

- **WHEN** a sell trade disposes the whole quantity of the only lot of a position
- **THEN** the history inventory has no lot
- **AND** the disposal result of that trade lists the lot with remaining quantity zero

#### Scenario: Large first-in first-out history

- **WHEN** a history alternates 400 buys of 2 units and 400 sells of 1.5 units on 800 consecutive days and uses the first-in first-out policy
- **THEN** the evaluation finishes within the test time limit
- **AND** 100 lots with a total quantity of 200 stay in the history inventory
- **AND** the retained cost and the disposed basis add up to the acquisition cost of all 400 buys

#### Scenario: Large weighted average history

- **WHEN** the same history uses the weighted average policy
- **THEN** the evaluation finishes within the test time limit
- **AND** every realized gain equals the value recorded before the change

### Requirement: Bounded context report validation

Validation of the context shares of a report SHALL look up each event of a context link in an index built once per read. Its cost SHALL grow linearly with the events and the links.

#### Scenario: Large context report

- **WHEN** a report reads 2000 events and each event has a link to the selected context, half of them full references and half of them shares of 4 out of 10
- **THEN** the report completes within the test time limit
- **AND** its net spending is exactly 14 for every pair of events
