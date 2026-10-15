## ADDED Requirements

### Requirement: Native budget and goal detail text meets the rendered contrast floor
Budget and goal detail owners SHALL explicitly project financial fact values with semantic primary text and explanatory footnote captions with the canonical generated secondary-label role, preserving exact financial values and hidden variants. Their light-mode ordinary text SHALL meet the current4.5:1 contrast floor.

#### Scenario: Budget detail regular value and caption
- **WHEN** the accepted EUR150 expense-limit detail is opened in light appearance
- **THEN** its exact regular limit value and Expense limit caption pass the native contrast check
- **AND** its period, schedule, dates, hidden projection and accepted limit do not change

#### Scenario: Goal detail regular value and caption
- **WHEN** accepted EUR300 target with fundedEUR0 is opened in light appearance
- **THEN** the target, funded value and meaningful no-cash-assignment caption pass the native contrast check
- **AND** the same accepted goal identity and Core progress remain in effect
