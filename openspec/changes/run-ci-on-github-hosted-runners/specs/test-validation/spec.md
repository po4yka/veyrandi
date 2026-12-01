## ADDED Requirements

### Requirement: Measured hosted CI phase bounds

CI SHALL keep admitted execution bounded at 60 minutes for source checks, 60 for Release exclusions, 240 for semantic analysis, 30 for signed preparation, 75 for the signed build of a native lane, 50 for each native lane, 10 for final verification and 20 for explicit candidate recording. Each outer step SHALL allow its unchanged execution cap and five minutes of bounded ownership cleanup. Each job limit SHALL be 350 minutes or less and SHALL cover every declared step bound. A timeout SHALL fail without omitting tests or granting acceptance. Existing native coordinators SHALL own their timeout in process, without a second subprocess coordinator that can kill them before their separately owned children are reaped.

#### Scenario: Full semantic work exceeds the old bound

- **WHEN** the retained complete semantic run spans91minutes49.852seconds of admitted elapsed metadata
- **THEN** CI provides the separately bounded 240-minute admitted semantic phase
- **AND** the outer step also permits bounded cleanup
- **AND** the allowance does not claim a faster future run or change native assertions

#### Scenario: Deadline at the native create receipt

- **WHEN** an admitted deadline arrives after device creation returns but before the exact UUID is saved
- **THEN** the creation receipt and owned metadata finish before the deadline is raised
- **AND** only the new device and its owned child processes are cleaned up
- **AND** the phase fails, no native body or lease begins, and unrelated resources remain intact

#### Scenario: Cancellation at a child-process receipt

- **WHEN** cancellation arrives after process creation returns but before the caller stores its handle
- **THEN** the exact child handle is stored before the original interruption or termination status propagates
- **AND** bounded cleanup reaps that direct child, including when group signalling is denied
- **AND** group cleanup errors remain visible failures or notes on the original cancellation, without granting cleanup acceptance

#### Scenario: Step limits stay inside the job limit

- **WHEN** a job declares its step limits
- **THEN** the job limit covers the sum of all outer step limits and is at most 350 minutes
- **AND** timeout, cancellation and nonzero child status remain failures with owned cleanup

## REMOVED Requirements

### Requirement: Measured CI phase bounds

**Reason**: The bounds assumed a machine-gate wait and a host-lock wait that a hosted runner does not have.

**Migration**: Use the requirement "Measured hosted CI phase bounds".
