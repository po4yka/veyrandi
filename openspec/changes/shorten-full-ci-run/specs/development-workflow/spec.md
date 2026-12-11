## ADDED Requirements

### Requirement: Weekday nights analyze the changed files

The Sunday scheduled run and each manual run SHALL analyze all first-party Swift files. The other scheduled runs SHALL analyze the iOS files changed since the commit of the newest earlier full run whose iOS analysis jobs all passed. That commit SHALL be an ancestor of the current commit. Otherwise the run SHALL analyze all files. The Mac analysis SHALL analyze all of its files in each full run.

#### Scenario: A weekday night after a passed analysis

- **WHEN** a weekday scheduled run finds an earlier full run whose iOS analysis passed at an ancestor commit
- **THEN** each iOS part analyzes only the changed iOS files of its share
- **AND** each part builds all files and fails on missing compiler evidence
- **AND** the run uses one iOS part for each 825 changed iOS files, at most four

#### Scenario: No passed analysis or a changed analysis input

- **WHEN** no earlier passed iOS analysis is found, the run history cannot be read, or an analysis input changed
- **THEN** the run analyzes all files in four parts

#### Scenario: A newer full run failed its iOS analysis

- **WHEN** the newest earlier full run with an iOS analysis result has a failed iOS analysis job
- **THEN** the run analyzes all files, so a finding in an unchanged file stays visible until a run passes

#### Scenario: Sunday and manual runs

- **WHEN** the Sunday schedule or a manual request starts a full run
- **THEN** it analyzes all files without a search for a base commit

## MODIFIED Requirements

### Requirement: CI on GitHub-hosted runners

Every CI job SHALL use a GitHub-hosted runner with read-only repository access, and Apple jobs SHALL select the pinned Xcode and SDK on xcode-27. No pull request code SHALL receive a credential, and fork pull request code MUST NOT run on an Apple runner. Full nightly CI SHALL verify Release, both semantic platforms, the unit and snapshot inventories and the package coverage floor. The XCUITest lanes SHALL run on the owner's Mac, not on a hosted runner.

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
- **THEN** Apple CI runs the selected checks with a read-only token and no secret
- **AND** `Merge gate` reports the result

#### Scenario: A secret is committed

- **WHEN** Git history contains a credential that the scanner rules detect
- **THEN** the Security secret scan and the repository check fail
- **AND** the report redacts the secret value

#### Scenario: Native lanes run in parallel

- **WHEN** a full run starts
- **THEN** the native group starts without a dependency on a semantic analysis job
- **AND** it makes one signed build, discovers the test targets and reuses that build for its assigned lanes
- **AND** it publishes the compiled discovery and its result receipts as artifacts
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

### Requirement: Validation lanes run in bounded time

The repository check MUST run the Python tool tests in parallel workers and MUST fail when a test fails, a module does not import, or a worker stops without a result. It SHALL report the number of tests that ran. A push to `main` SHALL analyze the Swift files changed since the previous `main` tip, or all files when that tip is unknown. CI SHALL run the Simulator gate on a fresh signed build of the native group. The Simulator test action SHALL NOT collect code coverage; the package coverage floor is the coverage gate.

#### Scenario: All tool tests pass

- **WHEN** the repository check runs the Python tool tests and every test passes
- **THEN** the test step succeeds and reports the number of tests that ran

#### Scenario: One tool test fails

- **WHEN** one test of many fails
- **THEN** the test step fails and names the failed test

#### Scenario: A test module does not import

- **WHEN** a test module raises an error on import
- **THEN** the test step fails and names the module

#### Scenario: Push with a known previous tip

- **WHEN** a push to `main` has a previous tip that is in the repository
- **THEN** analysis checks the Swift files changed since that tip

#### Scenario: Push without a known previous tip

- **WHEN** a push to `main` has no previous tip in the repository
- **THEN** analysis checks all Swift files

#### Scenario: Simulator gate after analysis

- **WHEN** CI runs the Simulator gate
- **THEN** the gate uses the fresh signed build directory of its native group and does not wait for the analysis build
- **AND** a local test lane uses its own build directory

### Requirement: Independent CI evidence

Release, source and platform analysis SHALL report separate results. Native jobs SHALL select the exact main test product and retain a separate device record and receipt for each executed lane. The final check SHALL bind each result to its successful producer in the same run, revision, SDK and discovery. It MAY consume the successful producer from an earlier attempt when only failed jobs run again.

#### Scenario: The iOS analyzer input is divided among jobs

- **WHEN** a full run analyzes the iOS compiler inputs
- **THEN** one to four jobs, one for each 825 selected files, each analyze one part of the same sorted file list, and the parts are disjoint and cover each selected file once
- **AND** each job checks the complete iOS compiler evidence before its part
- **AND** the final check fails when one of these jobs did not pass

#### Scenario: A failed group runs again

- **WHEN** the new group passes and the required upstream jobs have passed
- **THEN** the final check accepts only the current successful producers and their complete distinct receipts
- **AND** it rejects stale, incomplete, foreign or failed results
