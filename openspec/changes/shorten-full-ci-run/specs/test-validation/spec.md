## MODIFIED Requirements

### Requirement: Private owned native build reuse

CI SHALL run source checks and semantic analysis once. The native group SHALL make one fresh signed build in its own job, without data of a semantic analysis job, and reuse it only through a private current-run cache bound to source, absolute build checkout, owner, host and SDK. Wrong or unsafe cache inputs SHALL fail. Cleanup SHALL affect only validated current-run resources.

#### Scenario: Changed source or host

- **WHEN** a consumer sees different source, product hashes, host or SDK
- **THEN** it fails before tests rather than rebuilding or using a substitute

#### Scenario: Fresh signed products

- **WHEN** the native group prepares its products
- **THEN** it builds them in a new DerivedData directory of its private cache
- **AND** it fails when that directory already exists

#### Scenario: Cancellation and cleanup

- **WHEN** a native job fails or is cancelled
- **THEN** its ordinary diagnostic collectors and owned cleanup remain available
- **AND** missing work remains unaccepted and unrelated devices and caches remain intact
- **AND** each launched command owns a distinct process group, terminates and reaps its direct child, and stops descendants before returning the original cancellation status
- **AND** explicit snapshot recording uses the same cancellation boundary without signalling the parent or unrelated process groups

#### Scenario: Unsealed or source-mutated cache

- **WHEN** a consumer checks a cache before its signed products are sealed or after tracked source changes
- **THEN** reuse fails closed
- **AND** finalization can still remove only its own cache after a recording changes tracked baselines, using exact repository, checkout, run, attempt, commit, host, SDK, uid and directory identity
- **AND** cleanup does not change tracked source or remove a foreign cache

#### Scenario: Snapshot comparison

- **WHEN** a normal snapshot consumer runs
- **THEN** the exact supported profile is required and baseline recording remains disabled

### Requirement: Measured hosted CI phase bounds

CI SHALL bound source and Release at 60 minutes each, semantic analysis at 240, the signed build and discovery of the native group at 75, each native lane at 50, final verification at 10 and recording at 20. Outer steps SHALL allow five more minutes for cleanup. Each job SHALL cover its step limits within 350 minutes. Native coordinators SHALL own their deadline and reap their children before exit. A timeout MUST fail without omitting tests.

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
