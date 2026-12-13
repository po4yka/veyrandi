## ADDED Requirements

### Requirement: Independent restore selections

Restore SHALL keep a separate copy for each file selection.

#### Scenario: Independent restore selections

- **WHEN** a second restore starts before the first selection is released
- **THEN** neither selection can replace or remove the other copy
