## ADDED Requirements

### Requirement: Match the selected card facts
An analysis SHALL retain the meaning of the figures on the source card and require a new review when its source changes.

#### Scenario: Work equivalent
- **WHEN** the person asks about a work comparison
- **THEN** the prepared request uses that comparison and excludes unrelated spending
- **AND** the person confirms its cost and hours on the device or cloud route before the model runs

#### Scenario: Historical accounts
- **WHEN** a completed week contains expenses on a subsequently archived account
- **THEN** the analysis keeps the comparison consistent with the card or reports a scope change before sending

#### Scenario: Repeat an old question
- **WHEN** the same person asks again after another transaction
- **THEN** the app offers a fresh review with the selected period or a return to the source card and sends nothing automatically

#### Scenario: Converted comparison
- **WHEN** conversion leaves fractions of a minor unit across several categories
- **THEN** the prepared comparison uses the exact report totals before rounding and discloses conversion

#### Scenario: Repeat a saved work comparison
- **WHEN** the person reopens a work question from history with the same ledger generation
- **THEN** the app requires review of the saved cost and hours before another submission, even with a previous approval

#### Scenario: Review a converted comparison
- **WHEN** the app displays a weekly comparison in a reporting currency after conversion
- **THEN** the person can identify estimates during consent and in the answer, including with VoiceOver, without revealing hidden amounts
