## MODIFIED Requirements

### Requirement: Bilateral side event reconciliation
Core SHALL provide a pure check that a cross-space transfer matches its two side events: the event identities and spaces equal the transfer references, each event is a bilateral side with the correlation equal to the transfer identity, the source is outgoing and the destination is incoming, and the principal movement of each event equals the side amount. Both events SHALL have financial effect.

#### Scenario: Matching side events
- **WHEN** both events carry the transfer correlation, the right directions and movements equal to the side amounts
- **THEN** the check passes

#### Scenario: Mismatch
- **WHEN** an event has another correlation, the wrong direction, another identity or space, or a different principal amount
- **THEN** the check fails with an invalid value or missing reference error

#### Scenario: Removed side event
- **WHEN** one of the two side events is trashed
- **THEN** the check fails with an invalid state error
