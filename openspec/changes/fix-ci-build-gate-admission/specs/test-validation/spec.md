## ADDED Requirements

### Requirement: Shared machine-gate admission

Every heavy CI entry SHALL acquire the installed machine gate before execution. Its coordinator SHALL require the documented `BUILD_GATE_HELD=1` marker and SHALL NOT require host-specific slot metadata. It SHALL preserve child exit status and reject a missing or invalid held marker before launching the child.

#### Scenario: Gate provides the held marker without a slot

- **WHEN** the machine gate admits a phase with the held marker and no slot metadata
- **THEN** the phase runs and preserves its child's exit status

#### Scenario: Missing or invalid admission

- **WHEN** a phase has no valid held marker, with or without slot metadata
- **THEN** it fails before launching the child
- **AND** it does not invent admission metadata or bypass the machine gate
