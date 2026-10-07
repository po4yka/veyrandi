## ADDED Requirements

### Requirement: Deterministic report order
A report SHALL list rows in one defined order that does not depend on random identifiers or hash seeds. Events SHALL be ordered by the selected date, then financial date, then recording instant, then event id. Rows of one component SHALL follow the component and split order of the event, and the rows of a multi-account component SHALL follow account id. Grouped totals SHALL list groups in a defined key order: day groups by date, currency groups by currency code, purpose groups by the purpose declaration order, and category, counterparty and account groups by id, with the absent key first. Identical inputs SHALL give equal reports.

#### Scenario: Rows follow dates, not identifiers
- **WHEN** two events have the same selected date and different financial dates, and a third has an earlier selected date, and their ids sort in the reverse order
- **THEN** the report rows list the earlier selected date first, then the earlier financial date

#### Scenario: Multi-account rows are stable
- **WHEN** one component has movements in three accounts and the report is calculated 50 times
- **THEN** every report has the same row order, sorted by account id, and all reports are equal

#### Scenario: Day groups sort as dates
- **WHEN** rows exist on 9 October and 10 October, and on 9 September and 10 October
- **THEN** day groups list 9 October before 10 October and 9 September before 10 October

### Requirement: Report rate coverage and elapsed average
Savings rate SHALL require positive income and no gap that changes an income, expense or refund value. Relative period change SHALL require a positive previous net spending, no such gap in either report, and no report whose period extends past the cutoff. A rate gap for a row that is not income, expense or refund, and a cash-rate gap, SHALL NOT block either percentage. Average daily spending SHALL divide net spending by the days from the period start through the earlier of the period end and the cutoff, and SHALL be absent when no day of the period has elapsed. `FinancialReport.flowTotalsComplete` SHALL state whether every income, expense and refund row has a known value and every selected undated event contributes no such row.

#### Scenario: Unrelated gaps do not hide the savings rate
- **WHEN** income is 1000, net spending is 400, and an unrated transfer principal row in another currency also exists
- **THEN** savings rate is 0.60 and the report keeps its rate gap

#### Scenario: Unknown expense value hides the savings rate
- **WHEN** an expense row has no reporting rate
- **THEN** savings rate is absent and `flowTotalsComplete` is false

#### Scenario: Period in progress
- **WHEN** the period is 1 to 31 October, the cutoff is 10 October and 100 was spent
- **THEN** average daily spending is 10
- **AND** the report keeps the future-period gap

#### Scenario: No elapsed day
- **WHEN** the cutoff is before the period start
- **THEN** average daily spending is absent and no division by zero occurs

#### Scenario: Growth with a complete report
- **WHEN** aligned periods have spending 100 and 120 and no gap changes a flow value
- **THEN** change is 20 and relative change is 0.20

### Requirement: Aligned period comparison
A comparison SHALL require the same selection, date basis and reporting currency, and SHALL require the previous period to end before the current period starts. Unequal period lengths SHALL be allowed and `sameDuration` SHALL state whether the lengths are equal. Comparison gap ids SHALL name their side with the prefix `previous:` or `current:`.

#### Scenario: Swapped or overlapping periods
- **WHEN** the previous report starts after the current report starts, or the periods share a day
- **THEN** the comparison fails with an invalid value and returns no change

#### Scenario: Gap side
- **WHEN** only the previous report has a missing EUR rate
- **THEN** the comparison gap is `previous:report-rate:EUR` and no `current:` gap exists

### Requirement: Report group coverage
A report group SHALL state how many of its rows have an unknown reporting value and how many have an unknown cash side. A group total SHALL NOT be shown as complete when either count is positive.

#### Scenario: Group with an unrated currency
- **WHEN** every row of a Groceries group is in a currency without a reporting rate
- **THEN** the group expenses total is 0 and `unknownValueRows` equals the row count

#### Scenario: Complete group
- **WHEN** every row of a group has known values
- **THEN** both counts are 0

### Requirement: Report drill-down sources
Drill-down SHALL list the selected source of each report row as component, optional split, original amount and the exact selected share. The sum of the selected amounts of the sources SHALL equal the report total in the original currency of the component. A split or a context share SHALL NOT expose the whole component amount.

#### Scenario: Split selection
- **WHEN** a component of 100 has a 40 and a 60 split and the report selects the 40 split category
- **THEN** drill-down lists one source with the split and original amount 40
- **AND** the selected amount equals the report expense in the same currency

#### Scenario: Context share
- **WHEN** a context links half of an event and the report selects that context
- **THEN** each source of the event has share 1/2

### Requirement: Query-scoped report associations
Report validation SHALL check a tag link only when its tag is selected, and a context link only when its context is selected. It SHALL still require unique ids and the report space for all supplied links. A link that the query does not select SHALL NOT make a report fail. A selected link with a missing target event, component or split SHALL fail the report as a missing reference. When several selected links are invalid, the error SHALL come from the link with the lowest event id.

#### Scenario: Unselected broken link
- **WHEN** a context link refers to an event that is not in the ledger and the query selects no context
- **THEN** the report is calculated

#### Scenario: Selected broken link
- **WHEN** the query selects a context whose link refers to a missing event
- **THEN** the report fails with a missing reference

#### Scenario: Deterministic error
- **WHEN** a selected context has one link to a missing event and one apportioned link above its cap, on events with different ids
- **THEN** the error is the same in every run and comes from the lower event id

### Requirement: Trashed report selections
A report SHALL reject a selected tag or context whose own record has no financial effect. It SHALL ignore a context link that has no financial effect.

#### Scenario: Selecting a trashed context
- **WHEN** the query selects a context in the trashed state
- **THEN** the report fails with an invalid state and returns no rows

#### Scenario: Selecting a trashed tag
- **WHEN** the query selects a tag in the trashed state
- **THEN** the report fails with an invalid state

### Requirement: Per-currency context apportionment
An apportioned context share SHALL be capped by the sum of the event components in the currency of the share, and SHALL scale only components in that currency. A component whose currency has no share from the selected contexts SHALL get factor zero unless a full reference selects the event. An event with components in several currencies SHALL NOT fail a report.

#### Scenario: Mixed-currency event
- **WHEN** an event has an EUR expense 100 and a USD fee 10, and a context links an EUR share of 30
- **THEN** the report for that context shows 30 EUR of the expense, and the USD fee has factor zero
- **AND** the report is calculated

#### Scenario: Share above the currency cap
- **WHEN** an EUR share of 120 is linked to that event
- **THEN** the report fails with an out-of-range error for context shares

### Requirement: Bounded report cost
Report validation, row selection and ledger component lookup SHALL use indexes built once per read. Their cost SHALL grow linearly with events, links and rows, and report calculation SHALL stop when its task is cancelled.

#### Scenario: Large report
- **WHEN** a report reads 20000 events with a tag link on each and selects one tag
- **THEN** the report completes within the test time limit

#### Scenario: Cancelled report
- **WHEN** the task is cancelled during a report calculation
- **THEN** the calculation throws cancellation and returns no partial report

### Requirement: Exact report totals fail closed
Report totals SHALL stay exact rationals. When the exact sum of rows exceeds the 4096-digit rational bound, the report SHALL fail with `outOfRange("rational representation")` and SHALL NOT return a partial or rounded report.

#### Scenario: Totals beyond the digit bound
- **WHEN** a report sums rows with so many distinct rational denominators that the exact total exceeds 4096 digits
- **THEN** the report fails with an out-of-range error for the rational representation and returns no value
