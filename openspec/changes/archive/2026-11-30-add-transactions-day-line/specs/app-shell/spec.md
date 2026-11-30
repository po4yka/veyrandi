## ADDED Requirements

### Requirement: Transactions day line

While Search is off, Transactions SHALL show the day line below the period row: one thread for the period, a strand below it for the expense of each day, and a stem above it for the income of each day. The lengths SHALL use the report rows of the Over time chart in the reporting currency, for the records that the filters of the list return. The day line SHALL NOT move at rest. A day after today SHALL show only the thread at a lower strength.

#### Scenario: Usual month

- **WHEN** the selected month has an expense on 12 days and an income on 1 day
- **THEN** the day line shows 12 strands below the thread and 1 stem above it
- **AND** the longest strand is the day with the largest expense

#### Scenario: Category filter

- **WHEN** the person filters the list by one category
- **THEN** each strand shows only the expense of that category on its day

#### Scenario: Search

- **WHEN** Search is on
- **THEN** Transactions shows no day line

#### Scenario: Month after today

- **WHEN** the selected month starts after today
- **THEN** the day line shows the thread at the lower strength and no strand

### Requirement: Day line period

The period of the day line SHALL be the selected month, or the date range of the filters when the range has a start and an end. A period of 62 days or less SHALL have one slot for each day. A longer period SHALL have one slot for each calendar week, with the first weekday of the locale. Transactions SHALL show no day line for a period of more than 366 days, for a date range with one open end, and for the Draft, Planned, and Dated after today states.

#### Scenario: Date range of one year

- **WHEN** the date range of the filters is 1 January to 31 December of one year
- **THEN** the day line shows one slot for each calendar week

#### Scenario: Open date range

- **WHEN** the date range of the filters has a start and no end
- **THEN** Transactions shows no day line

### Requirement: Day line scale

The longest strand SHALL be the largest expense of a slot, and the longest stem the largest income. When the largest expense is more than two times the next largest expense, the scale SHALL fit the next largest expense, and the largest strand SHALL show a break mark and its amount. A strand of an amount above zero SHALL be visible.

#### Scenario: One large day

- **WHEN** one day has an expense of 940 EUR and the next largest day has 88 EUR
- **THEN** the strand of 88 EUR has the full length
- **AND** the strand of 940 EUR has the full length with a break mark and its amount with no fraction digits in the format of the locale

### Requirement: Day line selection

A tap on the day line SHALL select the nearest day that has a record on or before today and SHALL set the day filter of the list to that day. The day line SHALL stay in its place with each day of the period, with the selected day at full strength and a head in the tint, and each other day at a lower strength. A tap on the selected day SHALL remove the day filter. A tap on a week slot SHALL set the date range of the filters to the days of that week. The list SHALL NOT scroll.

#### Scenario: Tap on a day

- **WHEN** the person taps the day line at 17 September, which has one record
- **THEN** the list shows only the record of 17 September and the Day token
- **AND** the day line still shows each day of September

#### Scenario: Second tap

- **WHEN** the person taps the selected day again
- **THEN** the day filter is removed and the list shows the month

#### Scenario: Tap between days with records

- **WHEN** the person taps a day with no record
- **THEN** the nearest day with a record is selected

#### Scenario: Tap on a week

- **WHEN** the day line shows weeks and the person taps the week of 6 to 12 July
- **THEN** the date range of the filters is 6 July to 12 July
- **AND** the day line shows the seven days of that week

### Requirement: Day line states

While amounts are hidden, each day with a record SHALL show one short mark of one length, and the day line SHALL show no amount. A slot that has a record with no rate SHALL show no strand and no stem, and the thread across it SHALL be dashed. A period with no record SHALL show the thread alone at a lower height.

#### Scenario: Hidden amounts

- **WHEN** amounts are hidden and two days have records of 5 EUR and 500 EUR
- **THEN** the two days show marks of one length

#### Scenario: Missing rate

- **WHEN** a day has a record in a currency with no rate
- **THEN** the thread across that day is dashed and the day has no strand

#### Scenario: No records

- **WHEN** the selected month has no record
- **THEN** the day line shows the thread and no strand, above the text "No records in" with the month

### Requirement: Day line appearance

The end of a strand SHALL take the color of the category with the largest expense of its slot, and a stem SHALL use the positive color. With Increase Contrast the thread, the strands, and the stems SHALL use the label color with heavier strokes and no category color. In a right-to-left layout the first day SHALL be at the right.

#### Scenario: Increase Contrast

- **WHEN** Increase Contrast is on
- **THEN** each strand and each stem uses the label color
- **AND** an income is above the thread and an expense is below it

#### Scenario: Right to left

- **WHEN** the layout is right to left
- **THEN** the first day of the period is at the right end of the thread

### Requirement: Day line accessibility

The day line SHALL be one adjustable accessibility element with the label "Days of the period". With no selected day its value SHALL be the count of the days, or of the weeks for a period in weeks, that have records. With a selected day its value SHALL be the date, the count of its records, and its expense and its income; it SHALL have no amount while amounts are hidden or while the unit is time. An increment SHALL select the next day with a record, and a decrement the day before.

#### Scenario: Value at rest

- **WHEN** VoiceOver focus is on the day line of a month with records on 14 days
- **THEN** it reads "Days of the period, 14 days with records"

#### Scenario: Increment

- **WHEN** no day is selected and the person swipes up
- **THEN** the first day with a record is selected and VoiceOver reads its date and its amounts

## MODIFIED Requirements

### Requirement: Transactions summary tiles

While Search is off, Transactions SHALL show the count of the records of the selected period and one summary tile for each currency that has a record in it, below the period row and the day line. A transfer is a record. Each tile SHALL show the currency, the net result with its sign as its largest figure, and the income and the expense of that currency. While amounts are hidden, the tiles SHALL be absent.

#### Scenario: Zero income

- **WHEN** a currency has expense and no income in the selected month
- **THEN** its tile shows an income of zero

#### Scenario: VoiceOver reads the summary

- **WHEN** VoiceOver focus is on the summary
- **THEN** it reads the record count and, for each currency, the net result, the income, and the expense as one element

#### Scenario: Two currencies

- **WHEN** the selected month has records in EUR and in GEL
- **THEN** Transactions shows one EUR tile and one GEL tile
- **AND** each tile shows its net result, its income, and its expense

#### Scenario: Currency with only transfers

- **WHEN** the selected month has an expense in EUR and one transfer between two GEL accounts
- **THEN** Transactions shows one EUR tile and one GEL tile
- **AND** the GEL tile shows a net result of zero, an income of zero, and an expense of zero

#### Scenario: Accessibility text size

- **WHEN** the text size is an accessibility size
- **THEN** the tiles stand one below the other
- **AND** no figure is truncated

#### Scenario: Hidden amounts

- **WHEN** amounts are hidden
- **THEN** Transactions shows no summary tile
- **AND** it still shows the record count

#### Scenario: Empty month

- **WHEN** the selected month has no records
- **THEN** Transactions shows no summary tile
