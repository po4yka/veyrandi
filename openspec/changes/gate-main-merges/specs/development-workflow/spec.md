## ADDED Requirements

### Requirement: One required merge gate

Apple CI SHALL report one `Merge gate` result for each pull request to `main` and each push to `main`. The gate SHALL run when a needed job failed, was cancelled or was skipped. It SHALL pass only when route selection and the repository contracts passed and each other needed job passed when selected and was skipped when not selected. A fork pull request SHALL get a failing gate with a message.

#### Scenario: A selected check fails or is cancelled

- **WHEN** a pull request selects the Apple source check and that job fails or is cancelled
- **THEN** `Merge gate` fails

#### Scenario: A proposal-only change skips the Apple jobs

- **WHEN** every changed path belongs to an allowed proposal
- **THEN** the Apple jobs skip and `Merge gate` passes when the repository contracts pass

#### Scenario: A fork submits a pull request

- **WHEN** a ready pull request comes from a fork
- **THEN** no Apple job runs and `Merge gate` fails with a message that names the reason

### Requirement: Pull requests compile the iOS app

A same-repository pull request and a push to `main` that change an input of the iOS app, its widget extension or its share extension SHALL compile them for the Simulator with `./tools/build.sh`. The native test lanes SHALL NOT run on a pull request.

#### Scenario: A preview file loses an import

- **WHEN** a pull request changes a Swift file under `App`, `Widgets`, `Share` or `Sources`, or `project.yml` or `Package.swift`
- **THEN** the job `Build the iOS app` compiles the app and `Merge gate` fails when the compile fails

#### Scenario: A change has no iOS input

- **WHEN** a pull request changes only documents, Mac sources or tests
- **THEN** the iOS compile job skips and the gate accepts the skip

### Requirement: Superseded runs and main pushes

A newer run SHALL cancel an older run only within the same workflow, pull request and purpose. A push to main SHALL NOT be cancelled by a later push. Manual and scheduled full-scope runs SHALL share a group; changed-scope validation and explicit recording SHALL each have separate groups.

#### Scenario: Merge several pull requests in a row

- **WHEN** main receives a push while the run of an earlier push is in progress
- **THEN** both runs finish and each reports its own result

## MODIFIED Requirements

### Requirement: CI selects current validation without duplicate iteration

Apple CI SHALL validate same-repository pull requests to main in both draft and ready states, main pushes and explicit manual requests. The ready_for_review event SHALL trigger normal validation. Nightly full-scope semantic coverage SHALL stay separate from changed-scope validation, and the daily Security advisory scan SHALL remain. No top-level path filter SHALL leave a required check pending. Cancellation SHALL follow the requirement on superseded runs.

#### Scenario: Iterate on a draft PR

- **WHEN** a draft PR to main opens or changes
- **AND** its source branch is in this repository
- **THEN** the same route selects checks as for a ready pull request
- **AND** the merge gate reports the result of those checks
- **AND** making it ready triggers a new normal run

#### Scenario: Validate the final revision

- **WHEN** a ready same-repository PR changes or main receives a push
- **THEN** normal Apple and Security acceptance remains available without path filtering
- **AND** Release exclusions and the exact native result union remain required workflow checks

#### Scenario: Supersede a normal validation

- **WHEN** newer validation targets the same workflow, pull request and purpose
- **THEN** it cancels the equivalent earlier run, including manual/scheduled full-scope duplicates
- **AND** it does not cancel another pull request, a push to main, another workflow or another validation/recording purpose

#### Scenario: Scan changing security inputs

- **WHEN** the daily Security schedule runs on an unchanged revision
- **THEN** dependency advisories and the existing history/workflow checks still run

### Requirement: CI on GitHub-hosted runners

Every CI job SHALL use a GitHub-hosted runner with read-only repository access, and Apple jobs SHALL select the pinned Xcode and SDK on xcode-27. No pull request code SHALL receive a credential, and fork pull request code MUST NOT run on an Apple runner. Full nightly CI SHALL verify Release, both semantic platforms, the unit and snapshot inventories and the package coverage floor. The XCUITest lanes SHALL run on the owner's Mac, not on a hosted runner.

#### Scenario: A maintainer pushes to main

- **WHEN** a source change reaches `main` or a same-repository pull request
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
