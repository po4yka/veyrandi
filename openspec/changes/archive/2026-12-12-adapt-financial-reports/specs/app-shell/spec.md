## ADDED Requirements

### Requirement: Financial evidence and comparisons

Each visible or spoken financial result SHALL identify a supported value or a reason for its absence. Each capital group SHALL carry its own estimate in currency and time. The default Overview SHALL omit unsupported comparisons and repeated breakdowns while keeping details and saved arrangements accessible.

#### Scenario: Two purchases on the first day

- **WHEN** a new account has two expenses in the same category on one day
- **THEN** the default Overview keeps the account and records reachable without a one-day trend, a 100 percent ranking or a comparison to a week before coverage

#### Scenario: Mixed capital

- **WHEN** only liabilities use a conversion
- **THEN** liabilities and the affected net worth carry the estimate while the exact assets do not
- **AND** the rule also applies when only assets use a conversion

#### Scenario: Retained capital

- **WHEN** a person saves capital or the app retains month-end capital
- **THEN** the saved values retain their own estimate markers after a reload even if rates change

#### Scenario: Future period

- **WHEN** the person selects a future month
- **THEN** the app distinguishes the future period from missing history or a missing price

#### Scenario: Missing rate on a single category

- **WHEN** an expense cannot be valued in the reporting currency
- **THEN** the report explains the gap and offers a way to review rates even without a chart

#### Scenario: Empty subscription list

- **WHEN** the book has no applicable subscriptions
- **THEN** Analytics omits the empty yearly insight and its question

### Requirement: Financial screen hierarchy

The journal SHALL prioritize records and preserve search and day selection. Planning SHALL put active work before empty prompts. The report, calendar and summary controls SHALL stay readable and operable at accessibility sizes and in tablet panes. Hidden screens SHALL keep values and direction private.

#### Scenario: Large text

- **WHEN** the person changes range or calendar mode at an accessibility size
- **THEN** all choices have legible names, an accessible selection and a usable target

#### Scenario: Journal and plan

- **WHEN** a person views a short journal and a plan with a goal and no upcoming events
- **THEN** records and the active goal are easy to find and search and the calendar remain available

## MODIFIED Requirements

### Requirement: Transactions summary tiles

Below the period and day line, Transactions SHALL count all matching records including transfers. Show one tile per currency with the signed net result as the largest figure, income and expense. A single day with one currency and only one nonzero side MAY use the signed day total instead. Keep the full spoken breakdown and the full tile for time comparisons. Hide the tiles when amounts are hidden.

#### Scenario: One day of spending

- **WHEN** a single day has only expenses in one currency
- **THEN** the compact form shows the record count and the signed amount with the date
- **AND** VoiceOver retains the net amount, zero income and total expense

#### Scenario: Zero income

- **WHEN** a currency has expense and no income across multiple days in the selected month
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
