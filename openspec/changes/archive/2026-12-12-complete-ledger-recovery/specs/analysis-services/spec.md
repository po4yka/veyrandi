## ADDED Requirements

### Requirement: Preserve the facts behind a repeated question
An analysis SHALL keep the reviewed scope and distinguish missing conversion data from rounding.

#### Scenario: A week lacks a rate
- **WHEN** a selected week has an expense without a required rate
- **THEN** the person can see why comparison is unavailable and no partial change goes to the model

#### Scenario: Full refund
- **WHEN** spending and refunds cancel
- **THEN** the contributing records still count

#### Scenario: Repeat from a conversation
- **WHEN** a person repeats an earlier question after changing the scope
- **THEN** the app restores the relevant context or directs the person to review it again before sending
