# Spec Delta

## ADDED Requirements

### Requirement: Reset an example that cannot open

When the demonstration space cannot open, the error SHALL name the example and
offer Reset example instead of Retry. Reset example SHALL delete only the
demonstration space, including records the person added to it, then seed and
open a fresh example. Personal stores and the personal choice MUST NOT change.

#### Scenario: Reset a damaged example
- **WHEN** the example store cannot open and the person chooses Reset example
- **THEN** a fresh example Overview opens with Example data and Start with my data available

#### Scenario: Personal data stays
- **WHEN** the person resets the example
- **THEN** personal stores, personal preferences, and the personal choice do not change

#### Scenario: Personal error keeps Retry
- **WHEN** the personal records cannot open
- **THEN** the error offers Retry and no reset
