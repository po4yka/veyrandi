## ADDED Requirements

### Requirement: Reviewed color snapshot references

Existing color snapshot references SHALL match intended, reviewed source behavior on each exact supported profile. Recording SHALL create review candidates only. Normal comparisons SHALL remain exact and recording-disabled.

#### Scenario: Intended source color changes

- **WHEN** the committed caption role or selected Slate tint differs from an earlier reference
- **THEN** every candidate is inspected for exact text, layout, appearance and explained color regions
- **AND** primary meaning-changing status words remain primary
- **AND** each affected profile is generated on its own exact runtime

#### Scenario: Unexplained drift or incomplete validation

- **WHEN** any difference is unexplained or a profile has not passed normal comparison
- **THEN** that reference remains unaccepted
- **AND** no changed threshold, skipped test or recording result reports success
