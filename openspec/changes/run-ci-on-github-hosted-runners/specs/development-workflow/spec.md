## ADDED Requirements

### Requirement: CI on GitHub-hosted runners

Every workflow job SHALL run on a GitHub-hosted runner: Apple jobs on the label `xcode-27` and the other jobs on `ubuntu-latest`. A job MUST NOT depend on a runner that the maintainer operates. Each job limit MUST be 350 minutes or less. Apple jobs SHALL select Xcode 27.2 by path and MUST fail with a clear message when that path is absent. The job MUST NOT run automatically for pull requests from forks or dependency bots; a maintainer MAY run a reviewed bot branch by manual dispatch. Workflows MUST use `contents: read` permission, MUST NOT use `pull_request_target`, and MUST NOT give a secret to a job that runs pull request code. Workflows MUST NOT use features that the repository plan does not provide. A pinned scanner MUST check the full Git history for committed secrets in CI and in the repository check. A job that needs the result of another job SHALL receive it as an artifact or make it again.

#### Scenario: A maintainer pushes to main

- **WHEN** a commit reaches `main` or a same-repository pull request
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
- **THEN** the twelve lanes run in parallel and each builds its own signed products
- **AND** each lane receives the compiled discovery of `prepare` as an artifact and publishes its result receipt as an artifact
- **AND** `finalize` verifies the exact union of the twelve receipts against the plan derived from that discovery

## REMOVED Requirements

### Requirement: Private repository CI

**Reason**: The repository is public and no job runs on a runner that the maintainer operates.

**Migration**: Use the requirement "CI on GitHub-hosted runners".

### Requirement: Host-wide job coordination

**Reason**: Hosted jobs run on separate machines, so no job shares a host.

**Migration**: None. `tools/ci-host/` is deleted.
