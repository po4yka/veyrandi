## ADDED Requirements

### Requirement: Scoped storage and independent restore

Local data services SHALL validate archive structure independent of JSON formatting, authorize each financial operation, and preserve readable source evidence. A restored personal book SHALL start sync with its own authority. Related book data SHALL travel only within its authorized scope.

#### Scenario: Equivalent archive representation

- **WHEN** current archive JSON uses different whitespace or key order
- **THEN** restore validates the same structure, values and scope

#### Scenario: Mixed permissions

- **WHEN** a command includes an effect outside the current grant
- **THEN** the store rejects the whole command

#### Scenario: Restore into an independent book

- **WHEN** the destination starts personal sync
- **THEN** its new replica receives the destination data without obtaining source authority
