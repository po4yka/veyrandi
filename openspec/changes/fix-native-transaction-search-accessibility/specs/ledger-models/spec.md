## ADDED Requirements

### Requirement: Native record search states are explained accessibly
Native transaction rows SHALL expose selection accessibility values only in selection mode. Hidden search SHALL explain that amounts are not matched, while preserving existing current-space matching and correction behavior.

#### Scenario: Reading a normal record row
- **WHEN** selection mode is inactive
- **THEN** the record row has no Selected or Not selected accessibility value

#### Scenario: Searching while amounts are hidden
- **WHEN** native search is presented in hidden mode
- **THEN** a localized caption explains that amount matching is disabled
- **AND** non-amount search and accepted record corrections keep their existing behavior
