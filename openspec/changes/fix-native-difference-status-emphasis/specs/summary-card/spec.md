## ADDED Requirements

### Requirement: Difference status emphasis
The Difference card SHALL render the meaning-changing Estimate caption run in semantic label color even when the surrounding caption uses the canonical secondary-label color. The Incomplete hero SHALL retain semantic label color. Localized status wording, exact financial values, and layout SHALL remain unchanged.

#### Scenario: Estimate inside a secondary caption
- **WHEN** the Difference card shows an Estimate status
- **THEN** the status word uses label color
- **AND** Difference, separators, and period retain the secondary-label color

#### Scenario: Incomplete with an estimated complete side
- **WHEN** the card is Incomplete and a complete side uses an accepted older rate
- **THEN** the Incomplete hero and Estimate caption status use label color
- **AND** the rest of the caption retains the secondary-label color

#### Scenario: Incomplete without an Estimate status
- **WHEN** the card is Incomplete without an estimated complete side
- **THEN** its existing label-colored hero remains unchanged
- **AND** the caption keeps its existing secondary role and status wording
