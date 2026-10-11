## ADDED Requirements

### Requirement: Spending by place

Each report row SHALL carry the place reference of its event, or no place. A report grouped by place SHALL give one group for each referenced place and one group for rows without a place. The group expenses, refunds, and net spending SHALL use the same row flags as the report totals. Net spending is expenses minus refunds, so a refund at a place lowers the net spending of that place. An event excluded from reports SHALL add no row to any place group. The sum of the net spending of all place groups SHALL equal the net spending of the report when every flow row has a known value. A place group SHALL identify the place only by its reference. Two places with the same name SHALL stay separate groups.

#### Scenario: Refund at a place

- **WHEN** a report has a 30 expense and a 10 refund at place A, and a 20 expense without a place
- **THEN** the place A group has expenses 30, refunds 10, and net spending 20
- **AND** the group without a place has net spending 20, and the sum of both groups equals the report net spending of 40

#### Scenario: Excluded event at a place

- **WHEN** an expense event of 15 at place A is excluded from reports, and another expense of 25 at place A is not excluded
- **THEN** the place A group has one row and expenses 25

#### Scenario: Two places with one name

- **WHEN** two places have the same name and different ids, and each has one expense of 10
- **THEN** the report has two place groups, each with expenses 10

## MODIFIED Requirements

### Requirement: Deterministic report order
A report SHALL list rows in one defined order that does not depend on random identifiers or hash seeds. Events SHALL be ordered by the selected date, then financial date, then recording instant, then event id. Rows of one component SHALL follow the component and split order of the event, and the rows of a multi-account component SHALL follow account id. Grouped totals SHALL list groups in a defined key order: day groups by date, currency groups by currency code, purpose groups by the purpose declaration order, and category, counterparty, account and place groups by id, with the absent key first. Identical inputs SHALL give equal reports.

#### Scenario: Rows follow dates, not identifiers
- **WHEN** two events have the same selected date and different financial dates, and a third has an earlier selected date, and their ids sort in the reverse order
- **THEN** the report rows list the earlier selected date first, then the earlier financial date

#### Scenario: Multi-account rows are stable
- **WHEN** one component has movements in three accounts and the report is calculated 50 times
- **THEN** every report has the same row order, sorted by account id, and all reports are equal

#### Scenario: Day groups sort as dates
- **WHEN** rows exist on 9 October and 10 October, and on 9 September and 10 October
- **THEN** day groups list 9 October before 10 October and 9 September before 10 October

#### Scenario: Place groups sort by id
- **WHEN** rows exist at a place with a high id, without a place, and at a place with a low id
- **THEN** place groups list the absent place first, then the low id, then the high id
