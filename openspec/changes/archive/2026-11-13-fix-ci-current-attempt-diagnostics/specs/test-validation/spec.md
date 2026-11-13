## ADDED Requirements

### Requirement: Current-attempt CI diagnostic ownership

CI diagnostic collection SHALL select only native results registered for its current repository, run, attempt, commit, checkout and job before SDK access. Compact artifacts SHALL use a run/attempt/job-specific directory. Unknown ownership and unsafe paths SHALL fail collection. Failed-test export SHALL reject unreadable current results. Jobs that do not run native tests SHALL export no native results.

#### Scenario: Source job has an older corrupt result nearby

- **WHEN** the source job collects diagnostics and the checkout contains an older unreadable native result
- **THEN** the collector exports no native results and does not query that older bundle
- **AND** the old bundle cannot turn a successful source command into a failed source job

#### Scenario: Current native result has failures or was interrupted

- **WHEN** a current registered native result contains exact failed test identities, including after a nonzero native command
- **THEN** the collector retains original PNG and TXT attachments for those identities
- **AND** another attempt or job's results and compact attachments are excluded

#### Scenario: Current result is unreadable

- **WHEN** failed-test export reads the current registered result and it is incomplete or the SDK rejects it
- **THEN** collection exits nonzero and retains explicit collection errors and available compact facts
- **AND** a cached Passed summary cannot hide that error

#### Scenario: Ownership or path is unsafe

- **WHEN** a native receipt has a foreign identity, missing ownership, a symlink or an escaping result path
- **THEN** collection fails before querying that result through the SDK
