## ADDED Requirements

### Requirement: Identifier-based bounded shell assertions
UI and end-to-end tests SHALL find shell elements by accessibility identifier and SHALL wait for each element with a bounded timeout. A test SHALL NOT assert existence immediately after launch.

#### Scenario: Launch assertion
- **WHEN** the launch test checks the home title
- **THEN** it waits up to the bounded timeout for the element with the home title identifier

#### Scenario: Changed copy
- **WHEN** the visible home copy changes and the identifiers do not
- **THEN** the lifecycle and launch tests still find the elements

### Requirement: Order-independent text recognition
The maximum-text readability check SHALL sort recognized text observations by position, normalize whitespace and compare the title as a whole, so the result does not depend on the order or the line breaks that text recognition returns.

#### Scenario: Reordered observations
- **WHEN** text recognition returns the title lines in a different order
- **THEN** the check sorts them by position and still finds the title
