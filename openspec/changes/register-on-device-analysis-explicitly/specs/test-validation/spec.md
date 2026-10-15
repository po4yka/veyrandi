## ADDED Requirements

### Requirement: Explicit real-model qualification registration

Normal checks SHALL compile the real-model qualification method without registering it or emitting a disabled-test skip. Explicit qualification SHALL register and execute that unchanged method. Normal mandatory model readiness and failure tests SHALL remain registered. Normal results SHALL gain no model-generation credit or skip exception.

#### Scenario: Default validation

- **WHEN** normal host or Simulator tests are built without explicit capability registration
- **THEN** the optional real-generation method is absent from discovered tests
- **AND** its source still compiles and mandatory readiness and recovery tests execute

#### Scenario: Explicit available-model qualification

- **WHEN** the explicit capability build runs on a host with an available English model
- **THEN** the real adapter generates a grounded result with durable reopened history
- **AND** the ledger remains unchanged and original-result replay is verified

#### Scenario: Unavailable model during explicit qualification

- **WHEN** the explicit capability test finds its required model unavailable
- **THEN** it fails without a skipped or simulated positive result
