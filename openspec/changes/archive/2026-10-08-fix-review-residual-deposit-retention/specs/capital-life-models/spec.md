## ADDED Requirements

### Requirement: Cash retention default spending and neutral movements
The default spending purposes of a cash retention request SHALL be expense, fee and interest. The retained deposit purpose MUST NOT be a default spending purpose, because the cash of a retained deposit left the account with its deposit exposure. Cash retention replay SHALL ignore a movement with a zero amount: it consumes no lot, creates no receipt and creates no unmatched spending.

#### Scenario: Retention after exposure
- **WHEN** a deposit exposure of 500 leaves a unit that holds a dated receipt of 1000, and a later retained deposit of 200 has a zero movement on the same unit
- **THEN** the replay consumes 500 once, at the exposure date
- **AND** the retained deposit adds no consumption and no gap
- **AND** the default request does not contain the retained deposit purpose
