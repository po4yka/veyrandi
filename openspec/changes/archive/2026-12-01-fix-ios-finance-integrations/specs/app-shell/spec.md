## ADDED Requirements

### Requirement: Upcoming payment answer coverage
A payment shortcut SHALL give a negative answer for the next 14 days only when its snapshot covers that period.

#### Scenario: Upcoming payment answer coverage
- **WHEN** an older snapshot has no matching payment and ends before the last requested day
- **THEN** Siri and the snippet indicate that fresh data is needed
