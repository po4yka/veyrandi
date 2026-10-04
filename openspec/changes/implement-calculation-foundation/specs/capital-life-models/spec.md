# Spec Delta

## ADDED Requirements

### Requirement: Executed immutable snapshots
Calculation snapshots SHALL be created from a validated execution and retain its query, consistent read basis, captured input values and revisions, formula version, result, trace, rounding and coverage. Public callers MUST NOT attach an independently supplied result to an executed snapshot. Snapshot metadata and output currency MUST match the execution. Current-format fixtures SHALL use this same boundary.

#### Scenario: Snapshot retains execution evidence
- **WHEN** a EUR 12 plus EUR 8 execution is saved as a snapshot
- **THEN** the snapshot retains EUR 20 and the exact inputs, steps and basis that produced it
- **AND** later record changes cannot rewrite that historical result

#### Scenario: Snapshot scope is checked
- **WHEN** snapshot metadata belongs to another space or its output money conflicts with the query currency
- **THEN** snapshot construction fails without a valid replacement
