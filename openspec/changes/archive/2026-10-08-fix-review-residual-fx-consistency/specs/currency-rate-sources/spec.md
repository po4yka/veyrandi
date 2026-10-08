## ADDED Requirements

### Requirement: Credential store failures stay distinct in reads
A rate read SHALL keep a credential store failure apart from a rejected key and from a transport failure. When the provider fails with the credential store error and no cached table is used, the read SHALL throw that error unchanged. When a cached table is used after such a failure, the result SHALL carry that error as its refresh error. A read MUST NOT report this failure as unauthorized or as a transport failure.

#### Scenario: Locked store without a cache
- **WHEN** the provider fails with the credential store error and the cache holds no table
- **THEN** the read throws the credential store error
- **AND** the error is neither unauthorized nor a transport failure

#### Scenario: Locked store with a cached table
- **WHEN** the provider fails with the credential store error and the cache holds a table
- **THEN** the result has cache origin and its refresh error is the credential store error

#### Scenario: Rejected key stays unauthorized
- **WHEN** the provider fails with unauthorized and the cache holds a table
- **THEN** the refresh error of the result is unauthorized

### Requirement: Failed and empty refreshes keep cached evidence
A refresh that fails SHALL NOT write the cache. A table from another source SHALL NOT be saved. A refresh that returns an older table than the cached entry, or a table with no observations when the entry has observations, SHALL leave the entry unchanged, so a later failed refresh still serves the good table.

#### Scenario: Failed refresh writes nothing
- **WHEN** the provider fails and the cache holds a table
- **THEN** the cache receives no save call and the cached table is unchanged

#### Scenario: Table of another source
- **WHEN** the provider returns a table of another source
- **THEN** the read does not use it as a network result and the cache receives no save call

#### Scenario: Older refresh result
- **WHEN** the provider returns a table with an older retrieval time than the cached entry and a later refresh fails
- **THEN** the later read serves the newer cached table

#### Scenario: Empty refresh result
- **WHEN** the provider returns a table with no observations over a cached table that has observations and a later refresh fails
- **THEN** the later read serves the cached table with its observations
