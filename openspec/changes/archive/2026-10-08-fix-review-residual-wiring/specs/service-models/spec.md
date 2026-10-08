## ADDED Requirements

### Requirement: Evidence matching validates account bindings
The evidence matching records SHALL accept external account bindings. Evidence matching MUST fail with a duplicate identity when two active bindings claim the same external account identity, when two bindings share a record ID, or when a binding belongs to another space. Trashed and archived bindings MUST NOT count for uniqueness. Evidence matching SHALL capture each supplied binding as a calculation input.

#### Scenario: Duplicate active binding
- **WHEN** evidence matching receives two active bindings for one external account identity
- **THEN** the call fails with a duplicate identity

#### Scenario: Inactive duplicate
- **WHEN** one of the two bindings is archived
- **THEN** the call succeeds and the result lists both bindings as captured inputs

#### Scenario: Foreign binding
- **WHEN** a binding belongs to another space
- **THEN** the call fails with a scope mismatch
