## MODIFIED Requirements

### Requirement: Transactions month
Transactions SHALL keep a selected month, owned outside the view tree like its query. While Search is off and no date or day filter is set, the record list and its summary SHALL contain only the records of that month. Search and an explicit date or day filter SHALL ignore the month. Choosing a different month SHALL clear conflicting day and range filters. Search without a date filter SHALL name its all-time scope. A month with no records SHALL say so and name the month.

#### Scenario: Previous month

- **WHEN** the user selects the previous month in the period row of Transactions
- **THEN** the list and the summary show only the records of the previous month

#### Scenario: Search ignores the month

- **WHEN** the user searches for a payee that has records in two months
- **THEN** the results contain the records of both months

#### Scenario: Empty month

- **WHEN** the selected month has no records
- **THEN** Transactions states that the month has no records and names the month

#### Scenario: Change month after a day selection

- **WHEN** the person selects August after opening September 24 from the calendar
- **THEN** the chart, summary and records use August and other filters remain in effect

### Requirement: Spectrum on the Analytics root
The lead of the Analytics root SHALL show the spectrum below the expense figure when the report has at least two expense categories. The spectrum SHALL draw 24 threads that divide into one group for each of the four largest categories and Other, from the grouping that the category strip and the Flow chart use. Each group SHALL end at a label with the name, the amount, and a whole percent. The whole percents SHALL add up to 100. Each category with an amount SHALL have one thread or more.

#### Scenario: Five groups

- **WHEN** the Analytics root shows a period with more than five expense categories
- **THEN** the spectrum shows the four largest categories and Other, in the order of the category strip
- **AND** each label shows its amount and a whole percent, and the percents add up to 100

#### Scenario: One category

- **WHEN** the period has one expense category
- **THEN** the person can open that category without a redundant share chart

#### Scenario: Small category

- **WHEN** a category has less than one part in 24 of the expense
- **THEN** its group has one thread

## ADDED Requirements

### Requirement: Data-aware financial screens

The shell SHALL keep detail routes and amount privacy when it omits redundant charts and empty comparisons. Each income and expense value SHALL use its own estimate status. Changes to the presentation MUST preserve saved layout choices.

#### Scenario: First account and first purchase

- **WHEN** a book has an opening balance and then a single expense
- **THEN** the default Overview keeps the account easy to find and omits empty comparisons and repeated summaries

#### Scenario: Only expenses use a conversion

- **WHEN** a report has exact income in the reporting currency and converted expenses
- **THEN** the income remains exact in the summary and detail, and the expense retains its estimate

#### Scenario: Read the report with amounts hidden

- **WHEN** a person hides amounts
- **THEN** the new presentations do not reveal amounts through text, accessibility or chart geometry

### Requirement: Direct actions and readable forms

The app SHALL label the purpose of a filled balance, give a reason for an invalid expense, offer a direct way to create a missing goal and disable unavailable moves. The app SHALL preserve the selected scope on category detail and show comparable month information in the calendar.

#### Scenario: Create a goal

- **WHEN** a person with write access opens the first goal action
- **THEN** the goal form opens without an intermediate explanation page

#### Scenario: Correct an expense

- **WHEN** a person enters zero for an expense and then enters a valid amount
- **THEN** the error clears and the person can save with the selected account and category

#### Scenario: Read in Russian

- **WHEN** the person opens a new Russian demonstration and uses a larger text size
- **THEN** sample categories have Russian names, the person can read the amounts and access the primary actions
