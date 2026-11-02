## ADDED Requirements

### Requirement: Explicit accepted npm audit risk

The repository MUST audit the whole npm lock without installation scripts.
High and Critical findings MUST fail the gate except the owner's accepted
GHSA-vfj7-8cjw-p6xm advisory for braces <=3.0.3. The gate SHALL report this
accepted risk explicitly, including dependent-package findings caused only by
that advisory. Audit errors or unknown report structures MUST fail the gate.
Dependency versions SHALL remain unchanged for this exception.

#### Scenario: Only the accepted advisory is present

- **WHEN** npm reports GHSA-vfj7-8cjw-p6xm and its dependent-package entries
- **THEN** the gate reports the accepted risk and succeeds
- **AND** it does not claim that the vulnerability is fixed

#### Scenario: Another severe finding is present

- **WHEN** npm reports any other High or Critical advisory, including one in braces
- **THEN** the gate fails and reports the affected package

#### Scenario: The report is unavailable or incomplete

- **WHEN** audit retrieval fails or advisory references cannot be resolved
- **THEN** the gate fails without treating the accepted risk as a general exemption
