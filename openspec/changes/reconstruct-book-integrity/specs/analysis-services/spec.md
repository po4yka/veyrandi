## ADDED Requirements

### Requirement: Analysis retains the originating selection
An analysis opened from a card SHALL keep its period, eligible accounts and data basis. Opening it SHALL send nothing.

#### Scenario: Two completed weeks
- **WHEN** the person asks about November 2–8 and November 9–15 on November 18
- **THEN** the prepared comparison uses those two weeks with the card's import selection

#### Scenario: Annual subscriptions
- **WHEN** the person asks about the next twelve months of subscriptions
- **THEN** the scope describes the future charges for that interval
