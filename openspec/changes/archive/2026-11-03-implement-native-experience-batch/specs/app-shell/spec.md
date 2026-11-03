## ADDED Requirements

### Requirement: Native calendar day view
Transactions SHALL open a month calendar that shows the spending of each day and opens the records of a selected day.

#### Scenario: Empty day
- **WHEN** the person selects a day without records
- **THEN** the day shows "No records on this day"

### Requirement: Native What's new
The app SHALL show What's new once after an update to a version with listed changes. It SHALL NOT show at first launch, over another sheet, or over the app lock. Settings SHALL open it again.

#### Scenario: First launch
- **WHEN** the app starts for the first time
- **THEN** What's new does not show

### Requirement: Native month review story
The Reports list SHALL open a story of the last complete month and of the current month so far. Each amount SHALL have a source row.

#### Scenario: Current month
- **WHEN** the person opens the current month
- **THEN** the story says that the month is incomplete and through which day
