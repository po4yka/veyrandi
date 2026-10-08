## ADDED Requirements

### Requirement: Trashed record timestamps
A trashed record SHALL have a finite removal time that is not before its creation time. Its update time SHALL NOT be before its removal time, because removal is an update of the record.

#### Scenario: Update before removal
- **WHEN** record metadata is made with a removal time later than its update time
- **THEN** construction fails with an invalid value error

#### Scenario: Update at removal
- **WHEN** record metadata is made with an update time equal to its removal time
- **THEN** the metadata is accepted
