## ADDED Requirements

### Requirement: CI on GitHub-hosted runners

Every CI job SHALL use a GitHub-hosted runner with read-only repository access. Apple jobs SHALL select the pinned Xcode and SDK on xcode-27. Fork and bot PR code MUST NOT receive credentials or run on an Apple runner. Linux jobs MAY validate portable inputs. Full nightly CI SHALL verify Release, both semantic platforms, the unit and snapshot inventories and the package coverage floor. The XCUITest lanes (the eight UI batches, e2e and iPad) SHALL run on the owner's Mac, not on a hosted runner.

#### Scenario: A maintainer pushes to main

- **WHEN** a source change reaches `main` or a ready same-repository pull request
- **THEN** Apple CI runs on the runner labeled `xcode-27`
- **AND** it verifies Xcode build `27B52` and SDK 27.2 before validation

#### Scenario: The runner image lacks Xcode 27.2

- **WHEN** the path of Xcode 27.2 is absent on the runner
- **THEN** the setup step fails with a message that names the path

#### Scenario: A fork submits a pull request

- **WHEN** a pull request comes from a fork
- **THEN** Apple CI skips the job and no secret is available to fork code

#### Scenario: A dependency bot opens a pull request

- **WHEN** Dependabot or Renovate opens a pull request
- **THEN** Apple CI skips the job
- **AND** a maintainer can run the reviewed branch with `workflow_dispatch`

#### Scenario: A secret is committed

- **WHEN** Git history contains a credential that the scanner rules detect
- **THEN** the Security secret scan and the repository check fail
- **AND** the report redacts the secret value

#### Scenario: Native lanes run in parallel

- **WHEN** the nightly run reaches the native lanes
- **THEN** groups run in parallel and reuse one signed build for their assigned lanes
- **AND** each lane receives the compiled discovery of `prepare` as an artifact and publishes its result receipt as an artifact
- **AND** `finalize` verifies the receipts of the two hosted lanes against the plan derived from that discovery

#### Scenario: The XCUITest lanes stay off hosted runners

- **WHEN** a full hosted run plans its native groups
- **THEN** no hosted group runs a UI batch, e2e or iPad
- **AND** the final check rejects a missing hosted lane and a part of the UI batches

#### Scenario: A lane runs the scheme on the signed products

- **WHEN** a hosted lane runs its tests
- **THEN** it runs the scheme without a build on the signed DerivedData and passes the snapshot settings in its environment
- **AND** the sealed signed products stay the same
- **AND** no hosted check measures the coverage of App, Widgets or Share, because no hosted test bundle launches the app

### Requirement: Scoped hosted checks

CI SHALL use the complete changed-path range before it selects a shorter check for proposal-only changes. It SHALL check the specifications and scan all incoming commits for secrets. An unknown range or mixed changes SHALL select full checks. Nightly CI SHALL scan the full history. CI MAY reuse a successful source check only for the same trusted revision and equivalent inputs.

#### Scenario: A pull request changes only an active proposal

- **WHEN** every changed path belongs to an allowed proposal
- **THEN** CI validates the specifications and their repository contracts
- **AND** changes to scripts, workflows, or unknown paths select full checks

### Requirement: Independent CI evidence

Release, source and platform analysis SHALL report separate results. Native jobs SHALL select the exact main test product and retain a separate device record and receipt for each executed lane. The final check SHALL bind each result to its successful producer in the same run, revision, SDK and discovery. It MAY consume the successful producer from an earlier attempt when only failed jobs run again.

#### Scenario: The iOS analyzer input is divided among jobs

- **WHEN** a full run analyzes the iOS compiler inputs
- **THEN** four jobs each analyze one part of the same sorted file list, and the parts are disjoint and cover each file once
- **AND** each job checks the complete iOS compiler evidence before its part
- **AND** the final check fails when one of these jobs did not pass

#### Scenario: A failed group runs again

- **WHEN** the new group passes and the required upstream jobs have passed
- **THEN** the final check accepts only the current successful producers and their complete distinct receipts
- **AND** it rejects stale, incomplete, foreign or failed results

## REMOVED Requirements

### Requirement: Private repository CI

**Reason**: The repository is public and no job runs on a runner that the maintainer operates.

**Migration**: Use the requirement "CI on GitHub-hosted runners".

### Requirement: Host-wide job coordination

**Reason**: Hosted jobs run on separate machines, so no job shares a host.

**Migration**: None. `tools/ci-host/` is deleted.
