## ADDED Requirements

### Requirement: Financial report calendar

Monthly report queries and steps SHALL use Gregorian financial months. Weekly reports SHALL follow the accepted week-start preference.

#### Scenario: Financial report calendar remains correct

- **WHEN** The system calendar is non-Gregorian or the person changes the week start
- **THEN** Monthly queries keep Gregorian boundaries and weekly screens agree

### Requirement: Responsive native reports

Search and map interactions SHALL remain responsive with a large book. Chart actions SHALL remain reachable when targets cannot fit.

#### Scenario: Responsive native reports remains correct

- **WHEN** The person searches a large ledger, selects a place, or opens a dense subscription chart
- **THEN** Search work yields to typing and the screen lays out only the necessary content with reachable actions
